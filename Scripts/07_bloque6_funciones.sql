-- FreshSeat | SC-504 | Persona 1 | Bloque 6
-- Ejecutar en SQL Developer como FRESHSEAT con F5.
-- 12 funciones nuevas; conserva las 3 originales. No modifica registros.
SET SERVEROUTPUT ON

PROMPT Creando fn_cliente_activo
CREATE OR REPLACE FUNCTION fn_cliente_activo (p_id IN cliente.id_cliente%TYPE)
RETURN NUMBER IS
    v_activo cliente.activo%TYPE;
BEGIN
    SELECT activo INTO v_activo FROM cliente WHERE id_cliente = p_id;
    IF v_activo = 'S' THEN RETURN 1; END IF;
    RETURN 0;
EXCEPTION
    WHEN NO_DATA_FOUND THEN RETURN 0;
END;
/
SHOW ERRORS FUNCTION fn_cliente_activo

PROMPT Creando fn_trabajador_activo
CREATE OR REPLACE FUNCTION fn_trabajador_activo (p_id IN trabajador.id_trabajador%TYPE)
RETURN NUMBER IS
    v_activo trabajador.activo%TYPE;
BEGIN
    SELECT activo INTO v_activo FROM trabajador WHERE id_trabajador = p_id;
    IF v_activo = 'S' THEN RETURN 1; END IF;
    RETURN 0;
EXCEPTION
    WHEN NO_DATA_FOUND THEN RETURN 0;
END;
/
SHOW ERRORS FUNCTION fn_trabajador_activo

PROMPT Creando fn_servicio_activo
CREATE OR REPLACE FUNCTION fn_servicio_activo (p_id IN servicio.id_servicio%TYPE)
RETURN NUMBER IS
    v_activo servicio.activo%TYPE;
BEGIN
    SELECT activo INTO v_activo FROM servicio WHERE id_servicio = p_id;
    IF v_activo = 'S' THEN RETURN 1; END IF;
    RETURN 0;
EXCEPTION
    WHEN NO_DATA_FOUND THEN RETURN 0;
END;
/
SHOW ERRORS FUNCTION fn_servicio_activo

PROMPT Creando fn_precio_servicio
CREATE OR REPLACE FUNCTION fn_precio_servicio (p_id IN servicio.id_servicio%TYPE)
RETURN NUMBER IS
    v_valor servicio.precio%TYPE;
BEGIN
    SELECT precio INTO v_valor FROM servicio WHERE id_servicio = p_id;
    RETURN v_valor;
EXCEPTION
    WHEN NO_DATA_FOUND THEN RETURN NULL;
END;
/
SHOW ERRORS FUNCTION fn_precio_servicio

PROMPT Creando fn_duracion_servicio
CREATE OR REPLACE FUNCTION fn_duracion_servicio (p_id IN servicio.id_servicio%TYPE)
RETURN NUMBER IS
    v_valor servicio.duracion_minutos%TYPE;
BEGIN
    SELECT duracion_minutos INTO v_valor FROM servicio WHERE id_servicio = p_id;
    RETURN v_valor;
EXCEPTION
    WHEN NO_DATA_FOUND THEN RETURN NULL;
END;
/
SHOW ERRORS FUNCTION fn_duracion_servicio

PROMPT Creando fn_calcular_fin_cita
CREATE OR REPLACE FUNCTION fn_calcular_fin_cita (
    p_inicio IN DATE, p_id_servicio IN servicio.id_servicio%TYPE
) RETURN DATE IS
    v_minutos NUMBER;
BEGIN
    v_minutos := fn_duracion_servicio(p_id_servicio);
    IF p_inicio IS NULL OR v_minutos IS NULL THEN RETURN NULL; END IF;
    RETURN p_inicio + v_minutos / 1440;
END;
/
SHOW ERRORS FUNCTION fn_calcular_fin_cita

PROMPT Creando fn_total_citas_cliente
CREATE OR REPLACE FUNCTION fn_total_citas_cliente (p_id IN cliente.id_cliente%TYPE)
RETURN NUMBER IS
    v_total NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_total FROM cita WHERE id_cliente = p_id;
    RETURN v_total;
END;
/
SHOW ERRORS FUNCTION fn_total_citas_cliente

PROMPT Creando fn_total_citas_trabajador
CREATE OR REPLACE FUNCTION fn_total_citas_trabajador (p_id IN trabajador.id_trabajador%TYPE)
RETURN NUMBER IS
    v_total NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_total FROM cita c
    JOIN horario_trabajador h ON h.id_horario = c.id_horario
    WHERE h.id_trabajador = p_id;
    RETURN v_total;
END;
/
SHOW ERRORS FUNCTION fn_total_citas_trabajador

PROMPT Creando fn_total_ingresos
-- Valor de citas completadas; no equivale necesariamente a cobros efectivos.
-- Intervalo [p_desde, p_hasta): fecha inicial incluida, final excluida.
CREATE OR REPLACE FUNCTION fn_total_ingresos (p_desde IN DATE, p_hasta IN DATE)
RETURN NUMBER IS
    v_total NUMBER;
BEGIN
    IF p_desde IS NULL OR p_hasta IS NULL OR p_hasta <= p_desde THEN
        RAISE_APPLICATION_ERROR(-20080, 'Intervalo de fechas invalido');
    END IF;
    SELECT NVL(SUM(c.precio_acordado), 0) INTO v_total
    FROM cita c JOIN estado_cita e ON e.id_estado = c.id_estado
    WHERE e.nombre = 'Completada'
      AND c.fecha_hora_inicio >= p_desde AND c.fecha_hora_inicio < p_hasta;
    RETURN v_total;
END;
/
SHOW ERRORS FUNCTION fn_total_ingresos

PROMPT Creando fn_validar_correo
-- El correo es opcional, igual que en las restricciones de CLIENTE y TRABAJADOR.
CREATE OR REPLACE FUNCTION fn_validar_correo (p_correo IN VARCHAR2)
RETURN NUMBER IS
BEGIN
    IF p_correo IS NULL THEN RETURN 1; END IF;
    IF LENGTH(p_correo) <= 120 AND
       REGEXP_LIKE(p_correo, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$') THEN
        RETURN 1;
    END IF;
    RETURN 0;
END;
/
SHOW ERRORS FUNCTION fn_validar_correo

PROMPT Creando fn_total_servicios_trabajador
CREATE OR REPLACE FUNCTION fn_total_servicios_trabajador (p_id IN trabajador.id_trabajador%TYPE)
RETURN NUMBER IS
    v_total NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_total FROM trabajador_servicio ts
    JOIN trabajador t ON t.id_trabajador = ts.id_trabajador
    JOIN servicio s ON s.id_servicio = ts.id_servicio
    WHERE ts.id_trabajador = p_id AND t.activo = 'S' AND s.activo = 'S';
    RETURN v_total;
END;
/
SHOW ERRORS FUNCTION fn_total_servicios_trabajador

PROMPT Creando fn_validar_transicion_estado
-- Replica las reglas actuales de cambio de estado y cancelacion.
-- No modifica la cita. Los procedimientos existentes conservan sus validaciones.
CREATE OR REPLACE FUNCTION fn_validar_transicion_estado (
    p_actual IN VARCHAR2, p_nuevo IN VARCHAR2, p_inicio IN DATE
) RETURN NUMBER IS
BEGIN
    IF p_actual = 'Pendiente' AND p_nuevo = 'Confirmada' THEN
        RETURN 1;
    ELSIF p_actual = 'Confirmada' AND p_nuevo = 'Completada' THEN
        IF p_inicio IS NOT NULL AND p_inicio <= SYSDATE THEN RETURN 1; END IF;
    ELSIF p_actual IN ('Pendiente', 'Confirmada') AND p_nuevo = 'Cancelada' THEN
        RETURN 1;
    END IF;
    RETURN 0;
END;
/
SHOW ERRORS FUNCTION fn_validar_transicion_estado

PROMPT Inventario de funciones esperadas
SELECT object_name, status FROM user_objects
WHERE object_type = 'FUNCTION' AND object_name IN ('FN_NOMBRE_ESTADO',
 'FN_VALIDAR_SERVICIO_TRABAJADOR',
 'FN_DISPONIBILIDAD_CITA',
 'FN_CLIENTE_ACTIVO',
 'FN_TRABAJADOR_ACTIVO',
 'FN_SERVICIO_ACTIVO',
 'FN_PRECIO_SERVICIO',
 'FN_DURACION_SERVICIO',
 'FN_CALCULAR_FIN_CITA',
 'FN_TOTAL_CITAS_CLIENTE',
 'FN_TOTAL_CITAS_TRABAJADOR',
 'FN_TOTAL_INGRESOS',
 'FN_VALIDAR_CORREO',
 'FN_TOTAL_SERVICIOS_TRABAJADOR',
 'FN_VALIDAR_TRANSICION_ESTADO')
ORDER BY object_name;

SELECT COUNT(*) AS funciones_validas_de_15 FROM user_objects
WHERE object_type = 'FUNCTION' AND status = 'VALID' AND object_name IN ('FN_NOMBRE_ESTADO',
 'FN_VALIDAR_SERVICIO_TRABAJADOR',
 'FN_DISPONIBILIDAD_CITA',
 'FN_CLIENTE_ACTIVO',
 'FN_TRABAJADOR_ACTIVO',
 'FN_SERVICIO_ACTIVO',
 'FN_PRECIO_SERVICIO',
 'FN_DURACION_SERVICIO',
 'FN_CALCULAR_FIN_CITA',
 'FN_TOTAL_CITAS_CLIENTE',
 'FN_TOTAL_CITAS_TRABAJADOR',
 'FN_TOTAL_INGRESOS',
 'FN_VALIDAR_CORREO',
 'FN_TOTAL_SERVICIOS_TRABAJADOR',
 'FN_VALIDAR_TRANSICION_ESTADO');

PROMPT Errores de compilacion (debe devolver cero filas)
SELECT name, line, position, text FROM user_errors
WHERE type = 'FUNCTION' AND name IN ('FN_NOMBRE_ESTADO',
 'FN_VALIDAR_SERVICIO_TRABAJADOR',
 'FN_DISPONIBILIDAD_CITA',
 'FN_CLIENTE_ACTIVO',
 'FN_TRABAJADOR_ACTIVO',
 'FN_SERVICIO_ACTIVO',
 'FN_PRECIO_SERVICIO',
 'FN_DURACION_SERVICIO',
 'FN_CALCULAR_FIN_CITA',
 'FN_TOTAL_CITAS_CLIENTE',
 'FN_TOTAL_CITAS_TRABAJADOR',
 'FN_TOTAL_INGRESOS',
 'FN_VALIDAR_CORREO',
 'FN_TOTAL_SERVICIOS_TRABAJADOR',
 'FN_VALIDAR_TRANSICION_ESTADO') AND attribute = 'ERROR'
ORDER BY name, sequence;
