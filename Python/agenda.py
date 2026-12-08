"""Mantenimiento de horarios y asignaciones; sin SQL directo."""
from datetime import datetime
from flask import abort, current_app, flash, redirect, render_template, request, url_for
import oracledb
from db import listar, ejecutar
from mantenimientos import token, comprobar_token


def fecha(valor):
    return valor.strftime('%Y-%m-%dT%H:%M') if valor else ''


def mensaje_oracle(error):
    current_app.logger.error('Operación Oracle: %s', error)
    info = error.args[0]
    codigo = getattr(info, 'code', None)
    if codigo == 1:
        return 'La asignación ya existe o el registro está duplicado.'
    if codigo in range(20101, 20109):
        return str(getattr(info, 'message', error)).splitlines()[0]
    if codigo in (6550, 4043):
        return 'Falta instalar o compilar un procedimiento PL/SQL del módulo.'
    return 'Oracle rechazó la operación. Revisá las restricciones y la conexión.'


def entero(valor):
    try:
        n = int(valor)
        if n <= 0:
            raise ValueError
        return n
    except (ValueError, TypeError):
        raise ValueError('Seleccioná un registro válido.') from None


def registrar_agenda(app):
    def trabajadores():
        return listar('SP_LISTAR_TRABAJADORES')

    def servicios():
        return listar('SP_LISTAR_SERVICIOS')

    def horarios_datos():
        return listar('SP_LISTAR_HORARIOS')

    def asignaciones_datos():
        return listar('SP_LISTAR_ASIGNACIONES')

    def nombres(filas):
        return {r[0]: f'{r[1]} {r[2]}' for r in filas}

    @app.get('/horarios')
    def horarios():
        return render_template('horarios.html', filas=horarios_datos(), trabajadores=nombres(trabajadores()), csrf=token())

    @app.route('/horarios/nuevo', methods=['GET','POST'])
    @app.route('/horarios/<int:identificador>/editar', methods=['GET','POST'])
    def horario_form(identificador=None):
        opciones = trabajadores()
        fila = next((r for r in horarios_datos() if r[0] == identificador), None) if identificador is not None else None
        if identificador is not None and fila is None:
            abort(404)
        datos = {'trabajador': str(fila[1]), 'inicio': fecha(fila[2]), 'fin': fecha(fila[3])} if fila else {}
        if request.method == 'POST':
            comprobar_token()
            datos = request.form.to_dict()
            try:
                inicio = datetime.fromisoformat(datos.get('inicio',''))
                fin = datetime.fromisoformat(datos.get('fin',''))
                if inicio.tzinfo or fin.tzinfo or fin <= inicio:
                    raise ValueError('La fecha final debe ser posterior al inicio, en hora local.')
                if fila:
                    ejecutar('SP_ACTUALIZAR_HORARIO', [identificador, inicio, fin])
                else:
                    trabajador = entero(datos.get('trabajador'))
                    if trabajador not in {r[0] for r in opciones if r[-1] == 'S'}:
                        raise ValueError('Seleccioná un trabajador activo.')
                    ejecutar('SP_REGISTRAR_HORARIO', [trabajador, inicio, fin], devuelve_id=True)
                flash('Horario guardado correctamente.', 'success')
                return redirect(url_for('horarios'))
            except ValueError as error:
                flash(str(error), 'error')
            except oracledb.Error as error:
                flash(mensaje_oracle(error), 'error')
        return render_template('horario_form.html', datos=datos, opciones=opciones, fila=fila, csrf=token())

    @app.post('/horarios/<int:identificador>/eliminar')
    def horario_eliminar(identificador):
        comprobar_token()
        try:
            ejecutar('SP_ELIMINAR_HORARIO', [identificador])
            flash('Horario eliminado correctamente.', 'success')
        except oracledb.Error as error:
            flash(mensaje_oracle(error), 'error')
        return redirect(url_for('horarios'))

    @app.get('/asignaciones')
    def asignaciones():
        return render_template('asignaciones.html', filas=asignaciones_datos(), trabajadores=nombres(trabajadores()), servicios={r[0]:r[1] for r in servicios()}, csrf=token())

    @app.route('/asignaciones/nuevo', methods=['GET','POST'])
    @app.route('/asignaciones/<int:trabajador>/<int:servicio>/editar', methods=['GET','POST'])
    def asignacion_form(trabajador=None, servicio=None):
        ts, ss = trabajadores(), servicios()
        editando = trabajador is not None
        if editando and not any(r[:2] == (trabajador, servicio) for r in asignaciones_datos()):
            abort(404)
        datos = {'trabajador':str(trabajador),'servicio':str(servicio)} if editando else {}
        if request.method == 'POST':
            comprobar_token()
            datos = request.form.to_dict()
            try:
                t, s = entero(datos.get('trabajador')), entero(datos.get('servicio'))
                if t not in {r[0] for r in ts if r[-1]=='S'} or s not in {r[0] for r in ss if r[-1]=='S'}:
                    raise ValueError('Seleccioná un trabajador y un servicio activos.')
                if editando:
                    ejecutar('SP_ACTUALIZAR_ASIGNACION', [trabajador, servicio, t, s])
                else:
                    ejecutar('SP_ASIGNAR_SERVICIO', [t,s])
                flash('Asignación guardada correctamente.', 'success')
                return redirect(url_for('asignaciones'))
            except ValueError as error:
                flash(str(error), 'error')
            except oracledb.Error as error:
                flash(mensaje_oracle(error), 'error')
        return render_template('asignacion_form.html', datos=datos, trabajadores=ts, servicios=ss, editando=editando, csrf=token())

    @app.post('/asignaciones/<int:trabajador>/<int:servicio>/quitar')
    def asignacion_quitar(trabajador, servicio):
        comprobar_token()
        try:
            ejecutar('SP_QUITAR_SERVICIO', [trabajador, servicio])
            flash('Asignación eliminada correctamente.', 'success')
        except oracledb.Error as error:
            flash(mensaje_oracle(error), 'error')
        return redirect(url_for('asignaciones'))
