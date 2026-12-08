-- FreshSeat | Bloque 5 | Pruebas de lectura (SQL Developer, F5)
-- No cambia datos. Los listados de citas e ingresos pueden estar vacios.
PROMPT Clientes activos
SELECT * FROM vw_clientes_activos ORDER BY id_cliente;
PROMPT Trabajadores activos
SELECT * FROM vw_trabajadores_activos ORDER BY id_trabajador;
PROMPT Servicios activos
SELECT * FROM vw_servicios_activos ORDER BY id_servicio;
PROMPT Horarios
SELECT * FROM vw_horarios_trabajadores ORDER BY fecha_hora_inicio;
PROMPT Citas pendientes
SELECT * FROM vw_citas_pendientes ORDER BY fecha_hora_inicio;
PROMPT Historial
SELECT * FROM vw_historial_detalle ORDER BY fecha_cambio, id_historial;
PROMPT Ingresos mensuales
SELECT TO_CHAR(mes, 'YYYY-MM') AS periodo, total_citas, total_ingresos
FROM vw_ingresos_mensuales ORDER BY mes;
PROMPT Servicios populares
SELECT * FROM vw_servicios_populares ORDER BY total_citas DESC, servicio;
PROMPT Vistas originales
SELECT COUNT(*) AS total_asignaciones_activas FROM vw_trabajadores_servicios;
SELECT COUNT(*) AS total_citas FROM vw_citas_detalle;
