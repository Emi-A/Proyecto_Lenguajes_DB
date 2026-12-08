"""Reportes de FreshSeat mediante los procedimientos del Bloque 7."""
from flask import render_template
from db import listar, conexion


def registrar_reportes(app):
    @app.route('/reportes')
    def reportes():
        ingresos = listar('SP_REPORTE_INGRESOS')
        servicios = listar('SP_REPORTE_SERVICIOS')
        trabajadores = listar('SP_REPORTE_TRABAJADORES')
        clientes = listar('SP_REPORTE_CLIENTES')
        estados = listar('SP_REPORTE_ESTADOS')
        with conexion() as conn, conn.cursor() as cursor:
            salida = cursor.var(int)
            cursor.callproc('SP_GENERAR_FOLIO_REPORTE', [salida])
            folio = salida.getvalue()
        return render_template('reportes.html', folio=folio,
            ingresos=ingresos, servicios=servicios, trabajadores=trabajadores,
            clientes=clientes, estados=estados,
            total_citas=sum(r[2] for r in estados),
            total_ingresos=sum(r[2] for r in ingresos),
            total_completadas=sum(r[1] for r in ingresos),
            max_estados=max([r[2] for r in estados]+[1]),
            max_servicios=max([r[3] for r in servicios]+[1]))
