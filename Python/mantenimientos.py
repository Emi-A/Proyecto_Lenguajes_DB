"""Mantenimientos de clientes y servicios mediante procedimientos existentes."""
import re
import secrets
from decimal import Decimal, InvalidOperation
from flask import abort, current_app, flash, redirect, render_template, request, session, url_for
import oracledb
from db import listar, ejecutar

MODULOS = {
    'clientes': dict(titulo='Clientes', singular='cliente', sufijo='CLIENTE',
        columnas=['ID','Nombre','Apellidos','Teléfono','Correo','Estado'],
        campos=[('nombre','Nombre',60,True,'text'),('apellidos','Apellidos',100,True,'text'),('telefono','Teléfono',20,True,'tel'),('correo','Correo',120,False,'email')]),
    'servicios': dict(titulo='Servicios', singular='servicio', sufijo='SERVICIO',
        columnas=['ID','Nombre','Descripción','Duración (min)','Precio (CRC)','Estado'],
        campos=[('nombre','Nombre',100,True,'text'),('descripcion','Descripción',200,False,'text'),('duracion','Duración (minutos)',3,True,'number'),('precio','Precio (CRC)',11,True,'number')]),
    'trabajadores': dict(titulo='Trabajadores', singular='trabajador', sufijo='TRABAJADOR',
        columnas=['ID','Nombre','Apellidos','Teléfono','Correo','Estado'],
        campos=[('nombre','Nombre',60,True,'text'),('apellidos','Apellidos',100,True,'text'),('telefono','Teléfono',20,True,'tel'),('correo','Correo',120,False,'email')]),
}


def validar(modulo, datos):
    valores = []
    for clave, etiqueta, limite, requerido, tipo in modulo['campos']:
        valor = datos.get(clave, '').strip()
        if requerido and not valor:
            raise ValueError(f'{etiqueta}: campo obligatorio.')
        if tipo != 'number' and len(valor) > limite:
            raise ValueError(f'{etiqueta}: máximo {limite} caracteres.')
        if tipo == 'email' and valor and not re.fullmatch(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}', valor):
            raise ValueError('Ingresá un correo válido.')
        if clave == 'duracion':
            if not re.fullmatch(r'[0-9]{1,3}', valor) or not 1 <= int(valor) <= 999:
                raise ValueError('La duración debe ser un entero de 1 a 999 minutos.')
            valor = int(valor)
        if clave == 'precio':
            if not re.fullmatch(r'[0-9]{1,8}(\.[0-9]{1,2})?', valor):
                raise ValueError('El precio debe estar entre 0 y 99999999.99, con hasta dos decimales.')
            valor = Decimal(valor)
        valores.append(valor if valor != '' else None)
    return valores


def token():
    if 'csrf' not in session:
        session['csrf'] = secrets.token_hex(32)
    return session['csrf']


def comprobar_token():
    if not secrets.compare_digest(session.get('csrf', ''), request.form.get('csrf', '')) or not session.get('csrf'):
        abort(400)


def registrar_rutas(app):
    def obtener(modulo):
        return listar('SP_LISTAR_' + modulo['titulo'].upper())

    def buscar(modulo, identificador):
        fila = next((r for r in obtener(modulo) if r[0] == identificador), None)
        if fila is None:
            abort(404)
        return fila

    def listado(nombre):
        modulo = MODULOS[nombre]
        return render_template('mantenimiento.html', modulo=modulo, nombre=nombre, filas=obtener(modulo), csrf=token())

    def formulario(nombre, identificador=None):
        modulo = MODULOS.get(nombre)
        if modulo is None:
            abort(404)
        fila = buscar(modulo, identificador) if identificador is not None else None
        datos = {campo[0]: ('' if valor is None else str(valor)) for campo, valor in zip(modulo['campos'], fila[1:-1])} if fila else {}
        # Oracle puede devolver precios como float; normalizar para el formulario.
        if 'precio' in datos:
            datos['precio'] = format(Decimal(datos['precio']), '.2f')
        if request.method == 'POST':
            comprobar_token()
            datos = request.form.to_dict()
            try:
                valores = validar(modulo, datos)
                if identificador is None:
                    nuevo = ejecutar('SP_REGISTRAR_' + modulo['sufijo'], valores, devuelve_id=True)
                    flash(f'Registro creado correctamente. ID: {nuevo}.', 'success')
                else:
                    ejecutar('SP_ACTUALIZAR_' + modulo['sufijo'], [identificador, *valores])
                    flash('Registro actualizado correctamente.', 'success')
                return redirect(url_for(nombre))
            except ValueError as error:
                flash(str(error), 'error')
            except oracledb.Error as error:
                current_app.logger.error('Error al guardar: %s', error)
                codigo = getattr(error.args[0], 'code', None)
                flash('Ya existe un registro con ese correo o nombre.' if codigo == 1 else 'Oracle rechazó la operación. Revisá los datos o la conexión.', 'error')
        return render_template('formulario.html', modulo=modulo, nombre=nombre, datos=datos, identificador=identificador, csrf=token())

    @app.post('/<nombre>/<int:identificador>/desactivar')
    def desactivar(nombre, identificador):
        modulo = MODULOS.get(nombre)
        if modulo is None:
            abort(404)
        comprobar_token()
        fila = buscar(modulo, identificador)
        if fila[-1] == 'N':
            flash('El registro ya está inactivo.', 'error')
        else:
            try:
                ejecutar('SP_DESACTIVAR_' + modulo['sufijo'], [identificador])
                flash('Registro desactivado correctamente.', 'success')
            except oracledb.Error as error:
                current_app.logger.error('Error al desactivar: %s', error)
                flash('Oracle rechazó la desactivación. Revisá las restricciones del registro.', 'error')
        return redirect(url_for(nombre))

    app.add_url_rule('/trabajadores', 'trabajadores', lambda: listado('trabajadores'))
    app.add_url_rule('/clientes', 'clientes', lambda: listado('clientes'))
    app.add_url_rule('/servicios', 'servicios', lambda: listado('servicios'))
    app.add_url_rule('/<nombre>/nuevo', 'nuevo', formulario, methods=['GET','POST'])
    app.add_url_rule('/<nombre>/<int:identificador>/editar', 'editar', formulario, methods=['GET','POST'])
