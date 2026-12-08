-- FreshSeat | Persona 1 | Bloque 7
-- Ejecutar como FRESHSEAT con F5, despues de bloques 5 y 6.
-- No modifica tablas ni registros. La secuencia identifica ejecuciones de reportes.
SET SERVEROUTPUT ON
DECLARE
    v_total NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_total FROM user_sequences WHERE sequence_name = 'SEQ_REPORTE_FRESHSEAT';
    IF v_total = 0 THEN
        EXECUTE IMMEDIATE 'CREATE SEQUENCE seq_reporte_freshseat START WITH 1 INCREMENT BY 1 NOCYCLE NOCACHE';
    END IF;
END;
/
CREATE OR REPLACE PROCEDURE sp_generar_folio_reporte(p_folio OUT NUMBER) AS
BEGIN
    SELECT seq_reporte_freshseat.NEXTVAL INTO p_folio FROM dual;
END;
/
SHOW ERRORS PROCEDURE sp_generar_folio_reporte;

CREATE OR REPLACE PROCEDURE sp_reporte_ingresos(p_resultado OUT SYS_REFCURSOR) AS
BEGIN
    OPEN p_resultado FOR
        SELECT TO_CHAR(mes, 'YYYY-MM') AS periodo, total_citas, total_ingresos FROM vw_ingresos_mensuales ORDER BY mes;
END;
/
SHOW ERRORS PROCEDURE sp_reporte_ingresos;

CREATE OR REPLACE PROCEDURE sp_reporte_servicios(p_resultado OUT SYS_REFCURSOR) AS
BEGIN
    OPEN p_resultado FOR
        SELECT id_servicio, servicio, activo, total_citas FROM vw_servicios_populares ORDER BY total_citas DESC, servicio, id_servicio;
END;
/
SHOW ERRORS PROCEDURE sp_reporte_servicios;

CREATE OR REPLACE PROCEDURE sp_reporte_trabajadores(p_resultado OUT SYS_REFCURSOR) AS
BEGIN
    OPEN p_resultado FOR
        SELECT t.id_trabajador, t.nombre || ' ' || t.apellidos AS trabajador, fn_total_citas_trabajador(t.id_trabajador) AS total_citas FROM trabajador t ORDER BY total_citas DESC, trabajador, t.id_trabajador;
END;
/
SHOW ERRORS PROCEDURE sp_reporte_trabajadores;

CREATE OR REPLACE PROCEDURE sp_reporte_clientes(p_resultado OUT SYS_REFCURSOR) AS
BEGIN
    OPEN p_resultado FOR
        SELECT c.id_cliente, c.nombre || ' ' || c.apellidos AS cliente, fn_total_citas_cliente(c.id_cliente) AS total_citas FROM cliente c ORDER BY total_citas DESC, cliente, c.id_cliente;
END;
/
SHOW ERRORS PROCEDURE sp_reporte_clientes;

CREATE OR REPLACE PROCEDURE sp_reporte_estados(p_resultado OUT SYS_REFCURSOR) AS
BEGIN
    OPEN p_resultado FOR
        SELECT e.id_estado, e.nombre AS estado, COUNT(c.id_cita) AS total_citas FROM estado_cita e LEFT JOIN cita c ON c.id_estado=e.id_estado GROUP BY e.id_estado,e.nombre ORDER BY e.id_estado;
END;
/
SHOW ERRORS PROCEDURE sp_reporte_estados;

SELECT object_name, object_type, status FROM user_objects WHERE object_name IN ('SP_REPORTE_INGRESOS','SP_REPORTE_SERVICIOS','SP_REPORTE_TRABAJADORES','SP_REPORTE_CLIENTES','SP_REPORTE_ESTADOS','SP_GENERAR_FOLIO_REPORTE','SEQ_REPORTE_FRESHSEAT') ORDER BY object_type,object_name;
SELECT name,line,position,text FROM user_errors WHERE name IN ('SP_REPORTE_INGRESOS','SP_REPORTE_SERVICIOS','SP_REPORTE_TRABAJADORES','SP_REPORTE_CLIENTES','SP_REPORTE_ESTADOS','SP_GENERAR_FOLIO_REPORTE') ORDER BY name,sequence;
