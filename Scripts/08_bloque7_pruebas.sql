-- FreshSeat | Bloque 7 | Pruebas F5
-- Solo lectura, salvo consumo de dos folios de secuencia (normal y no reversible).
SET SERVEROUTPUT ON
DECLARE
    v_cursor SYS_REFCURSOR;
    v_id NUMBER;
    v_nombre VARCHAR2(200);
    v_activo VARCHAR2(1);
    v_total NUMBER;
    v_monto NUMBER;
    v_periodo VARCHAR2(7);
    v_filas NUMBER;
    v_esperado NUMBER;
    v_folio1 NUMBER;
    v_folio2 NUMBER;
    v_ok NUMBER := 0;
    v_error NUMBER := 0;
    PROCEDURE comprobar(p_nombre VARCHAR2, p_condicion BOOLEAN) IS
    BEGIN
        IF p_condicion THEN
            v_ok := v_ok + 1;
            DBMS_OUTPUT.PUT_LINE('OK - ' || p_nombre);
        ELSE
            v_error := v_error + 1;
            DBMS_OUTPUT.PUT_LINE('ERROR - ' || p_nombre);
        END IF;
    END;
BEGIN
    sp_reporte_ingresos(v_cursor);
    v_filas := 0;
    LOOP
        FETCH v_cursor INTO v_periodo, v_total, v_monto;
        EXIT WHEN v_cursor%NOTFOUND;
        v_filas := v_filas + 1;
    END LOOP;
    CLOSE v_cursor;
    SELECT COUNT(*) INTO v_esperado FROM vw_ingresos_mensuales;
    comprobar('SP_REPORTE_INGRESOS: ' || v_filas || ' filas', v_filas = v_esperado);
    sp_reporte_servicios(v_cursor);
    v_filas := 0;
    LOOP
        FETCH v_cursor INTO v_id, v_nombre, v_activo, v_total;
        EXIT WHEN v_cursor%NOTFOUND;
        v_filas := v_filas + 1;
    END LOOP;
    CLOSE v_cursor;
    SELECT COUNT(*) INTO v_esperado FROM vw_servicios_populares;
    comprobar('SP_REPORTE_SERVICIOS: ' || v_filas || ' filas', v_filas = v_esperado);
    sp_reporte_trabajadores(v_cursor);
    v_filas := 0;
    LOOP
        FETCH v_cursor INTO v_id, v_nombre, v_total;
        EXIT WHEN v_cursor%NOTFOUND;
        v_filas := v_filas + 1;
    END LOOP;
    CLOSE v_cursor;
    SELECT COUNT(*) INTO v_esperado FROM trabajador;
    comprobar('SP_REPORTE_TRABAJADORES: ' || v_filas || ' filas', v_filas = v_esperado);
    sp_reporte_clientes(v_cursor);
    v_filas := 0;
    LOOP
        FETCH v_cursor INTO v_id, v_nombre, v_total;
        EXIT WHEN v_cursor%NOTFOUND;
        v_filas := v_filas + 1;
    END LOOP;
    CLOSE v_cursor;
    SELECT COUNT(*) INTO v_esperado FROM cliente;
    comprobar('SP_REPORTE_CLIENTES: ' || v_filas || ' filas', v_filas = v_esperado);
    sp_reporte_estados(v_cursor);
    v_filas := 0;
    LOOP
        FETCH v_cursor INTO v_id, v_nombre, v_total;
        EXIT WHEN v_cursor%NOTFOUND;
        v_filas := v_filas + 1;
    END LOOP;
    CLOSE v_cursor;
    SELECT COUNT(*) INTO v_esperado FROM estado_cita;
    comprobar('SP_REPORTE_ESTADOS: ' || v_filas || ' filas', v_filas = v_esperado);
    sp_generar_folio_reporte(v_folio1);
    sp_generar_folio_reporte(v_folio2);
    comprobar('Folios crecientes: ' || v_folio1 || ', ' || v_folio2, v_folio2 > v_folio1);
    DBMS_OUTPUT.PUT_LINE('Pruebas exitosas: ' || v_ok);
    DBMS_OUTPUT.PUT_LINE('Pruebas fallidas: ' || v_error);
    IF v_error > 0 THEN
        RAISE_APPLICATION_ERROR(-20090, 'Pruebas de reportes fallidas');
    END IF;
END;
/
-- Mostrar resultados de los cinco cursores (incluidos los vacios).

PROMPT SP_REPORTE_INGRESOS
VARIABLE rc0 REFCURSOR
EXEC sp_reporte_ingresos(:rc0);
PRINT rc0

PROMPT SP_REPORTE_SERVICIOS
VARIABLE rc1 REFCURSOR
EXEC sp_reporte_servicios(:rc1);
PRINT rc1

PROMPT SP_REPORTE_TRABAJADORES
VARIABLE rc2 REFCURSOR
EXEC sp_reporte_trabajadores(:rc2);
PRINT rc2

PROMPT SP_REPORTE_CLIENTES
VARIABLE rc3 REFCURSOR
EXEC sp_reporte_clientes(:rc3);
PRINT rc3

PROMPT SP_REPORTE_ESTADOS
VARIABLE rc4 REFCURSOR
EXEC sp_reporte_estados(:rc4);
PRINT rc4
