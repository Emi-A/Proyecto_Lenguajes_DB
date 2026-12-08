-- Consultas para interfaz; conserva procedimientos originales y su historial.
CREATE OR REPLACE PROCEDURE sp_listar_citas_web(p_resultado OUT SYS_REFCURSOR) AS
BEGIN
    OPEN p_resultado FOR SELECT id_cita,id_cliente,cliente,id_horario,id_trabajador,trabajador,id_servicio,servicio,id_estado,estado,fecha_hora_inicio,fecha_hora_fin,precio_acordado,observaciones FROM vw_citas_detalle ORDER BY fecha_hora_inicio DESC,id_cita DESC;
END;
/
SHOW ERRORS PROCEDURE sp_listar_citas_web;
CREATE OR REPLACE PROCEDURE sp_listar_historial_web(p_resultado OUT SYS_REFCURSOR) AS
BEGIN
    OPEN p_resultado FOR SELECT h.id_historial,h.id_cita,h.fecha_cambio,a.nombre,n.nombre,h.descripcion FROM historial_cita h LEFT JOIN estado_cita a ON a.id_estado=h.id_estado_anterior JOIN estado_cita n ON n.id_estado=h.id_estado_nuevo ORDER BY h.fecha_cambio DESC,h.id_historial DESC;
END;
/
SHOW ERRORS PROCEDURE sp_listar_historial_web;
