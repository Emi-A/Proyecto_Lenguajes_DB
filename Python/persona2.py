from flask import render_template, request, redirect, url_for, flash
import oracledb
from db import listar, ejecutar
from mantenimientos import token, comprobar_token

ESTADOS_BASE = ('Pendiente', 'Confirmada', 'Completada', 'Cancelada')


def registrar_persona2(app):
    @app.get('/estados')
    def estados():
        return render_template('estados.html', filas=listar('SP_LISTAR_ESTADOS'), base=ESTADOS_BASE, csrf=token())

    @app.post('/estados/guardar')
    def estado_guardar():
        comprobar_token()
        try:
            nombre = request.form.get('nombre', '').strip()
            identificador = request.form.get('id', type=int)
            if not nombre or len(nombre) > 30:
                raise ValueError('Ingrese un nombre de hasta 30 caracteres.')
            if identificador is None:
                ejecutar('SP_REGISTRAR_ESTADO', [nombre], devuelve_id=True)
            else:
                ejecutar('SP_ACTUALIZAR_ESTADO', [identificador, nombre])
            flash('Estado guardado.', 'success')
        except (ValueError, oracledb.Error) as error:
            flash(str(error).splitlines()[0], 'error')
        return redirect(url_for('estados'))

    @app.post('/estados/<int:identificador>/eliminar')
    def estado_eliminar(identificador):
        comprobar_token()
        try:
            ejecutar('SP_ELIMINAR_ESTADO', [identificador])
            flash('Estado eliminado.', 'success')
        except oracledb.Error as error:
            flash(str(error).splitlines()[0], 'error')
        return redirect(url_for('estados'))

    @app.post('/historial/nota')
    def nota_guardar():
        comprobar_token()
        cita = request.form.get('cita', type=int)
        identificador = request.form.get('id', type=int)
        texto = request.form.get('texto', '').strip()
        try:
            if not texto or len(texto) > 244:
                raise ValueError('Ingrese una nota de hasta 244 caracteres.')
            if identificador is None:
                if cita is None:
                    raise ValueError('Indique una cita válida.')
                ejecutar('SP_REGISTRAR_NOTA_HISTORIAL', [cita, texto], devuelve_id=True)
            else:
                ejecutar('SP_ACTUALIZAR_NOTA_HISTORIAL', [identificador, texto])
            flash('Nota guardada.', 'success')
        except (ValueError, oracledb.Error) as error:
            flash(str(error).splitlines()[0], 'error')
        return redirect(url_for('historial', cita=cita) if cita is not None else url_for('historial'))

    @app.post('/historial/nota/<int:identificador>/eliminar')
    def nota_eliminar(identificador):
        comprobar_token()
        cita = request.form.get('cita', type=int)
        try:
            ejecutar('SP_ELIMINAR_NOTA_HISTORIAL', [identificador])
            flash('Nota eliminada.', 'success')
        except oracledb.Error as error:
            flash(str(error).splitlines()[0], 'error')
        return redirect(url_for('historial', cita=cita) if cita is not None else url_for('historial'))
