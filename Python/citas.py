"""Agenda de citas e historial mediante procedimientos Oracle existentes."""
from datetime import datetime
from flask import abort, current_app, flash, redirect, render_template, request, url_for
import oracledb
from db import listar, ejecutar
from mantenimientos import token, comprobar_token
from agenda import entero, fecha


def error_cita(error):
    current_app.logger.error('Operación de cita: %s', error)
    info = error.args[0]
    if 20000 <= getattr(info, 'code', 0) <= 20999:
        return str(getattr(info, 'message', error)).splitlines()[0]
    return 'Oracle rechazó la operación. Revisá la conexión y los objetos PL/SQL.'


def registrar_citas(app):
    def datos_citas():
        return listar('SP_LISTAR_CITAS_WEB')

    @app.get('/citas')
    def citas():
        return render_template('citas.html', filas=datos_citas(), csrf=token())

    @app.route('/citas/nueva', methods=['GET', 'POST'])
    @app.route('/citas/<int:identificador>/editar', methods=['GET', 'POST'])
    def cita_form(identificador=None):
        fila = next((r for r in datos_citas() if r[0]==identificador), None) if identificador is not None else None
        if identificador is not None and fila is None:
            abort(404)
        if fila and fila[9] not in ('Pendiente','Confirmada'):
            flash('La cita ya está cerrada.', 'error')
            return redirect(url_for('citas'))
        clientes = listar('SP_LISTAR_CLIENTES')
        servicios = listar('SP_LISTAR_SERVICIOS')
        trabajadores = {r[0]: f'{r[1]} {r[2]}' for r in listar('SP_LISTAR_TRABAJADORES')}
        horarios = listar('SP_LISTAR_HORARIOS')
        datos = dict(cliente=str(fila[1]), horario=str(fila[3]), servicio=str(fila[6]), inicio=fecha(fila[10]), observaciones=fila[13] or '') if fila else {}
        if request.method == 'POST':
            comprobar_token()
            datos = request.form.to_dict()
            try:
                horario = entero(datos.get('horario'))
                servicio = entero(datos.get('servicio'))
                inicio = datetime.fromisoformat(datos.get('inicio',''))
                if inicio.tzinfo is not None:
                    raise ValueError('Ingresá la fecha sin zona horaria.')
                obs = datos.get('observaciones','').strip()
                if len(obs)>250:
                    raise ValueError('Observaciones: máximo 250 caracteres.')
                if fila:
                    ejecutar('SP_ACTUALIZAR_CITA',[identificador,horario,servicio,inicio,obs or None])
                else:
                    cliente = entero(datos.get('cliente'))
                    identificador = ejecutar('SP_REGISTRAR_CITA',[cliente,horario,servicio,inicio,obs or None], devuelve_id=True)
                flash(f'Cita {identificador} guardada correctamente.', 'success')
                return redirect(url_for('citas'))
            except ValueError as error:
                flash(str(error), 'error')
            except oracledb.Error as error:
                flash(error_cita(error), 'error')
        return render_template('cita_form.html', fila=fila, datos=datos, clientes=clientes, servicios=servicios, horarios=horarios, trabajadores=trabajadores, csrf=token())

    @app.post('/citas/<int:identificador>/<accion>')
    def cita_accion(identificador, accion):
        comprobar_token()
        if accion not in ('confirmar','completar','cancelar'):
            abort(404)
        try:
            if accion=='cancelar':
                ejecutar('SP_CANCELAR_CITA',[identificador])
            else:
                ejecutar('SP_CAMBIAR_ESTADO_CITA',[identificador, {'confirmar':'Confirmada','completar':'Completada'}[accion]])
            flash('Estado actualizado correctamente.', 'success')
        except oracledb.Error as error:
            flash(error_cita(error), 'error')
        return redirect(url_for('citas'))

    @app.get('/historial')
    def historial():
        identificador = request.args.get('cita', type=int)
        filas = listar('SP_LISTAR_HISTORIAL_WEB')
        if identificador is not None:
            filas = [r for r in filas if r[1]==identificador]
        return render_template('historial.html', filas=filas, identificador=identificador, csrf=token())
