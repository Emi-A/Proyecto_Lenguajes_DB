-- FreshSeat | Bloque 6 | Pruebas de solo lectura
SET SERVEROUTPUT ON
DECLARE
    v_ok NUMBER := 0;
    v_fail NUMBER := 0;
    v_total NUMBER;
    v_inicio DATE := DATE '2026-12-15' + 9/24;
    v_desde DATE := DATE '2000-01-01';
    v_hasta DATE := DATE '2100-01-01';
    PROCEDURE verificar(p_nombre VARCHAR2, p_real NUMBER, p_esperado NUMBER) IS
    BEGIN
        IF p_real = p_esperado OR (p_real IS NULL AND p_esperado IS NULL) THEN
            v_ok := v_ok + 1;
            DBMS_OUTPUT.PUT_LINE('OK - ' || p_nombre || ': ' || NVL(TO_CHAR(p_real),'NULL'));
        ELSE
            v_fail := v_fail + 1;
            DBMS_OUTPUT.PUT_LINE('FALLO - ' || p_nombre || ': real=' || NVL(TO_CHAR(p_real),'NULL') || ', esperado=' || NVL(TO_CHAR(p_esperado),'NULL'));
        END IF;
    END;
BEGIN
    FOR r IN (SELECT id_cliente, activo FROM cliente) LOOP
        verificar('Cliente activo ' || r.id_cliente, fn_cliente_activo(r.id_cliente), CASE WHEN r.activo='S' THEN 1 ELSE 0 END);
        SELECT COUNT(*) INTO v_total FROM cita WHERE id_cliente=r.id_cliente;
        verificar('Citas cliente ' || r.id_cliente, fn_total_citas_cliente(r.id_cliente), v_total);
    END LOOP;
    FOR r IN (SELECT id_trabajador, activo FROM trabajador) LOOP
        verificar('Trabajador activo ' || r.id_trabajador, fn_trabajador_activo(r.id_trabajador), CASE WHEN r.activo='S' THEN 1 ELSE 0 END);
        SELECT COUNT(*) INTO v_total FROM cita c JOIN horario_trabajador h ON h.id_horario=c.id_horario WHERE h.id_trabajador=r.id_trabajador;
        verificar('Citas trabajador ' || r.id_trabajador, fn_total_citas_trabajador(r.id_trabajador), v_total);
        SELECT COUNT(*) INTO v_total FROM vw_trabajadores_servicios WHERE id_trabajador=r.id_trabajador;
        verificar('Servicios activos trabajador ' || r.id_trabajador, fn_total_servicios_trabajador(r.id_trabajador), v_total);
    END LOOP;
    FOR r IN (SELECT id_servicio, activo, precio, duracion_minutos FROM servicio) LOOP
        verificar('Servicio activo ' || r.id_servicio, fn_servicio_activo(r.id_servicio), CASE WHEN r.activo='S' THEN 1 ELSE 0 END);
        verificar('Precio servicio ' || r.id_servicio, fn_precio_servicio(r.id_servicio), r.precio);
        verificar('Duracion servicio ' || r.id_servicio, fn_duracion_servicio(r.id_servicio), r.duracion_minutos);
        verificar('Fin cita en minutos ' || r.id_servicio, ROUND((fn_calcular_fin_cita(v_inicio,r.id_servicio)-v_inicio)*1440), r.duracion_minutos);
    END LOOP;
    SELECT NVL(SUM(c.precio_acordado),0) INTO v_total FROM cita c JOIN estado_cita e ON e.id_estado=c.id_estado WHERE e.nombre='Completada' AND c.fecha_hora_inicio>=v_desde AND c.fecha_hora_inicio<v_hasta;
    verificar('Ingresos del periodo',fn_total_ingresos(v_desde,v_hasta),v_total);
    BEGIN
        v_total := fn_total_ingresos(v_hasta,v_desde);
        verificar('Rechazo de intervalo invalido',0,1);
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE=-20080 THEN verificar('Rechazo de intervalo invalido',1,1); ELSE RAISE; END IF;
    END;
    verificar('Correo valido',fn_validar_correo('prueba@freshseat.com'),1);
    verificar('Correo invalido',fn_validar_correo('correo-invalido'),0);
    verificar('Correo opcional',fn_validar_correo(NULL),1);
    verificar('Cliente inexistente',fn_cliente_activo(NULL),0);
    verificar('Trabajador inexistente',fn_trabajador_activo(NULL),0);
    verificar('Servicio inexistente',fn_servicio_activo(NULL),0);
    verificar('Precio inexistente',fn_precio_servicio(NULL),NULL);
    verificar('Duracion inexistente',fn_duracion_servicio(NULL),NULL);
    verificar('Fin cita sin servicio',CASE WHEN fn_calcular_fin_cita(v_inicio,NULL) IS NULL THEN 1 ELSE 0 END,1);
    verificar('Pendiente a Confirmada',fn_validar_transicion_estado('Pendiente','Confirmada',SYSDATE+1),1);
    verificar('Confirmada a Completada pasada',fn_validar_transicion_estado('Confirmada','Completada',SYSDATE-1),1);
    verificar('Confirmada a Completada futura',fn_validar_transicion_estado('Confirmada','Completada',SYSDATE+1),0);
    verificar('Pendiente a Cancelada',fn_validar_transicion_estado('Pendiente','Cancelada',SYSDATE+1),1);
    verificar('Confirmada a Cancelada',fn_validar_transicion_estado('Confirmada','Cancelada',SYSDATE+1),1);
    verificar('Completada a Cancelada',fn_validar_transicion_estado('Completada','Cancelada',SYSDATE-1),0);
    verificar('Cancelada a Confirmada',fn_validar_transicion_estado('Cancelada','Confirmada',SYSDATE+1),0);
    DBMS_OUTPUT.PUT_LINE('=======================================');
    DBMS_OUTPUT.PUT_LINE('Pruebas exitosas: ' || v_ok);
    DBMS_OUTPUT.PUT_LINE('Pruebas fallidas: ' || v_fail);
    IF v_fail > 0 THEN RAISE_APPLICATION_ERROR(-20081,'Existen pruebas fallidas'); END IF;
END;
/
