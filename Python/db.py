"""Acceso a Oracle exclusivamente mediante objetos PL/SQL."""
from contextlib import contextmanager
import oracledb
from flask import current_app

@contextmanager
def conexion():
    with oracledb.connect(**current_app.config['ORACLE_PARAMS']) as conn:
        try:
            yield conn
        except Exception:
            conn.rollback()
            raise

def listar(procedimiento):
    with conexion() as conn, conn.cursor() as cursor, conn.cursor() as resultado:
        cursor.callproc(procedimiento, [resultado])
        return resultado.fetchall()


def ejecutar(procedimiento, parametros, devuelve_id=False):
    """Ejecuta una operación PL/SQL y confirma solo si termina correctamente."""
    with conexion() as conn, conn.cursor() as cursor:
        argumentos = list(parametros)
        salida = cursor.var(int) if devuelve_id else None
        if salida is not None:
            argumentos.append(salida)
        cursor.callproc(procedimiento, argumentos)
        identificador = salida.getvalue() if salida is not None else None
        conn.commit()
        return identificador
