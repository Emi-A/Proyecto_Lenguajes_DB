-- FreshSeat: complemento no destructivo para la interfaz de asignaciones.
-- Ejecutar conectado como FRESHSEAT, despues de 03_trabajadores.sql.
CREATE OR REPLACE PROCEDURE sp_listar_asignaciones (
    p_resultado OUT SYS_REFCURSOR
) AS
BEGIN
    OPEN p_resultado FOR
        SELECT id_trabajador, id_servicio, fecha_asignacion
        FROM trabajador_servicio
        ORDER BY id_trabajador, id_servicio;
END;
/
SHOW ERRORS PROCEDURE sp_listar_asignaciones;

CREATE OR REPLACE PROCEDURE sp_actualizar_asignacion (
    p_trabajador IN NUMBER,
    p_servicio IN NUMBER,
    p_nuevo_trabajador IN NUMBER,
    p_nuevo_servicio IN NUMBER
) AS
BEGIN
    IF p_trabajador = p_nuevo_trabajador AND p_servicio = p_nuevo_servicio THEN
        RETURN;
    END IF;
    SAVEPOINT cambio_asignacion;
    BEGIN
        sp_quitar_servicio(p_trabajador, p_servicio);
        sp_asignar_servicio(p_nuevo_trabajador, p_nuevo_servicio);
    EXCEPTION WHEN OTHERS THEN
        ROLLBACK TO cambio_asignacion;
        RAISE;
    END;
END;
/
SHOW ERRORS PROCEDURE sp_actualizar_asignacion;
