-- FreshSeat | SC-504 | Persona 1 | Bloque 5
-- Ejecutar como FRESHSEAT en SQL Developer (F5).
-- Requiere las tablas del Avance 2. No modifica datos.
SET SERVEROUTPUT ON

PROMPT 1. Clientes activos
CREATE OR REPLACE VIEW vw_clientes_activos AS
SELECT id_cliente, nombre, apellidos, telefono, correo, activo
FROM cliente
WHERE activo = 'S'
WITH READ ONLY;

PROMPT 2. Trabajadores activos
CREATE OR REPLACE VIEW vw_trabajadores_activos AS
SELECT id_trabajador, nombre, apellidos, telefono, correo, activo
FROM trabajador
WHERE activo = 'S'
WITH READ ONLY;

PROMPT 3. Servicios activos
CREATE OR REPLACE VIEW vw_servicios_activos AS
SELECT id_servicio, nombre, descripcion, duracion_minutos, precio, activo
FROM servicio
WHERE activo = 'S'
WITH READ ONLY;

PROMPT 4. Horarios de trabajadores
CREATE OR REPLACE VIEW vw_horarios_trabajadores AS
SELECT h.id_horario, h.id_trabajador,
       t.nombre || ' ' || t.apellidos AS trabajador,
       h.fecha_hora_inicio, h.fecha_hora_fin, t.activo
FROM horario_trabajador h
JOIN trabajador t ON t.id_trabajador = h.id_trabajador
WITH READ ONLY;

PROMPT 5. Citas pendientes
CREATE OR REPLACE VIEW vw_citas_pendientes AS
SELECT c.id_cita, c.id_cliente,
       cl.nombre || ' ' || cl.apellidos AS cliente,
       h.id_trabajador, t.nombre || ' ' || t.apellidos AS trabajador,
       c.id_servicio, s.nombre AS servicio, e.nombre AS estado,
       c.fecha_hora_inicio, c.fecha_hora_fin, c.precio_acordado
FROM cita c
JOIN cliente cl ON cl.id_cliente = c.id_cliente
JOIN horario_trabajador h ON h.id_horario = c.id_horario
JOIN trabajador t ON t.id_trabajador = h.id_trabajador
JOIN servicio s ON s.id_servicio = c.id_servicio
JOIN estado_cita e ON e.id_estado = c.id_estado
WHERE e.nombre = 'Pendiente'
WITH READ ONLY;

PROMPT 6. Historial detallado
CREATE OR REPLACE VIEW vw_historial_detalle AS
SELECT h.id_historial, h.id_cita, h.id_estado_anterior,
       a.nombre AS estado_anterior, h.id_estado_nuevo,
       n.nombre AS estado_nuevo, h.fecha_cambio, h.descripcion
FROM historial_cita h
LEFT JOIN estado_cita a ON a.id_estado = h.id_estado_anterior
JOIN estado_cita n ON n.id_estado = h.id_estado_nuevo
WITH READ ONLY;

PROMPT 7. Ingresos por mes de citas completadas
-- Usa el precio acordado de cada cita, no el precio vigente del catalogo.
-- Representa valor de servicios completados; no confirma cobros efectivos.
CREATE OR REPLACE VIEW vw_ingresos_mensuales AS
SELECT TRUNC(c.fecha_hora_inicio, 'MM') AS mes,
       COUNT(*) AS total_citas,
       SUM(c.precio_acordado) AS total_ingresos
FROM cita c
JOIN estado_cita e ON e.id_estado = c.id_estado
WHERE e.nombre = 'Completada'
GROUP BY TRUNC(c.fecha_hora_inicio, 'MM')
WITH READ ONLY;

PROMPT 8. Servicios populares
-- Cuenta todas las citas salvo canceladas, incluyendo servicios sin citas.
CREATE OR REPLACE VIEW vw_servicios_populares AS
SELECT s.id_servicio, s.nombre AS servicio, s.activo,
       COUNT(CASE WHEN e.nombre <> 'Cancelada' THEN c.id_cita END) AS total_citas
FROM servicio s
LEFT JOIN cita c ON c.id_servicio = s.id_servicio
LEFT JOIN estado_cita e ON e.id_estado = c.id_estado
GROUP BY s.id_servicio, s.nombre, s.activo
WITH READ ONLY;

PROMPT Inventario de las diez vistas esperadas
SELECT object_name, status
FROM user_objects
WHERE object_type = 'VIEW'
AND object_name IN (
 'VW_TRABAJADORES_SERVICIOS','VW_CITAS_DETALLE',
 'VW_CLIENTES_ACTIVOS','VW_TRABAJADORES_ACTIVOS','VW_SERVICIOS_ACTIVOS',
 'VW_HORARIOS_TRABAJADORES','VW_CITAS_PENDIENTES','VW_HISTORIAL_DETALLE',
 'VW_INGRESOS_MENSUALES','VW_SERVICIOS_POPULARES')
ORDER BY object_name;

SELECT COUNT(*) AS vistas_validas_de_10
FROM user_objects
WHERE object_type = 'VIEW' AND status = 'VALID'
AND object_name IN (
 'VW_TRABAJADORES_SERVICIOS','VW_CITAS_DETALLE',
 'VW_CLIENTES_ACTIVOS','VW_TRABAJADORES_ACTIVOS','VW_SERVICIOS_ACTIVOS',
 'VW_HORARIOS_TRABAJADORES','VW_CITAS_PENDIENTES','VW_HISTORIAL_DETALLE',
 'VW_INGRESOS_MENSUALES','VW_SERVICIOS_POPULARES');

PROMPT Errores de compilacion (debe devolver cero filas)
SELECT name, line, position, text FROM user_errors
WHERE type = 'VIEW' AND name IN (
 'VW_TRABAJADORES_SERVICIOS','VW_CITAS_DETALLE',
 'VW_CLIENTES_ACTIVOS','VW_TRABAJADORES_ACTIVOS','VW_SERVICIOS_ACTIVOS',
 'VW_HORARIOS_TRABAJADORES','VW_CITAS_PENDIENTES','VW_HISTORIAL_DETALLE',
 'VW_INGRESOS_MENSUALES','VW_SERVICIOS_POPULARES')
ORDER BY name, sequence;
