"""FreshSeat — interfaz web local."""
from flask import Flask, render_template
import oracledb
from conexion_oracle import configurar_conexion
from db import listar
from mantenimientos import registrar_rutas
from agenda import registrar_agenda
from citas import registrar_citas
from reportes import registrar_reportes
import secrets


def crear_app(parametros):
    app = Flask(__name__)
    app.config['ORACLE_PARAMS'] = parametros
    app.secret_key = secrets.token_hex(32)
    registrar_rutas(app)
    registrar_agenda(app)
    registrar_citas(app)
    registrar_reportes(app)

    @app.route('/')
    def inicio():
        clientes = listar('SP_LISTAR_CLIENTES')
        servicios = listar('SP_LISTAR_SERVICIOS')
        estados = listar('SP_LISTAR_ESTADOS')
        return render_template('index.html', clientes=clientes, servicios=servicios, estados=estados)

    @app.route('/estados')
    def estados():
        return render_template('listado.html', titulo='Estados de cita', columnas=['ID', 'Estado'], filas=listar('SP_LISTAR_ESTADOS'))

    @app.errorhandler(oracledb.Error)
    def error_oracle(error):
        app.logger.error('Error Oracle: %s', error)
        return render_template('error.html'), 503

    return app


if __name__ == '__main__':
    try:
        parametros = configurar_conexion()
        with oracledb.connect(**parametros):
            print('Conexión con Oracle exitosa.')
        crear_app(parametros).run(host='127.0.0.1', port=5000, debug=False, use_reloader=False)
    except (oracledb.Error, ValueError, OSError) as error:
        print('No se pudo iniciar FreshSeat:', error)
