-- FreshSeat | Paquetes

SET SERVEROUTPUT ON

-- 1. PKG_CLIENTES
-- 1.1 PKG_CLIENTES: especificación
CREATE OR REPLACE PACKAGE pkg_clientes AS
    PROCEDURE registrar(
        p_nombre     IN cliente.nombre%TYPE,
        p_apellidos  IN cliente.apellidos%TYPE,
        p_telefono   IN cliente.telefono%TYPE,
        p_correo     IN cliente.correo%TYPE,
        p_id_cliente OUT cliente.id_cliente%TYPE
    );
    PROCEDURE actualizar(
        p_id_cliente IN cliente.id_cliente%TYPE,
        p_nombre     IN cliente.nombre%TYPE,
        p_apellidos  IN cliente.apellidos%TYPE,
        p_telefono   IN cliente.telefono%TYPE,
        p_correo     IN cliente.correo%TYPE
    );
    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE desactivar(p_id_cliente IN cliente.id_cliente%TYPE);
    FUNCTION esta_activo(p_id_cliente IN cliente.id_cliente%TYPE) RETURN NUMBER;
    FUNCTION total_citas(p_id_cliente IN cliente.id_cliente%TYPE) RETURN NUMBER;

    -- Cursor explicito: clientes activos con al menos p_minimo citas no canceladas.
    FUNCTION contar_frecuentes(p_minimo IN NUMBER) RETURN NUMBER;
    -- Cursor explicito (OPEN/FETCH/CLOSE): imprime clientes activos y sus citas.
    PROCEDURE imprimir_resumen;
END pkg_clientes;
/

-- 1.2 PKG_CLIENTES: cuerpo
CREATE OR REPLACE PACKAGE BODY pkg_clientes AS
    CURSOR c_clientes_activos IS
        SELECT c.id_cliente,
               c.nombre || ' ' || c.apellidos AS cliente,
               (SELECT COUNT(*)
                  FROM cita ci JOIN estado_cita e ON e.id_estado = ci.id_estado
                 WHERE ci.id_cliente = c.id_cliente
                   AND e.nombre <> 'Cancelada') AS citas_vigentes
        FROM cliente c
        WHERE c.activo = 'S'
        ORDER BY c.id_cliente;

    PROCEDURE registrar(
        p_nombre     IN cliente.nombre%TYPE,
        p_apellidos  IN cliente.apellidos%TYPE,
        p_telefono   IN cliente.telefono%TYPE,
        p_correo     IN cliente.correo%TYPE,
        p_id_cliente OUT cliente.id_cliente%TYPE
    ) IS
    BEGIN
        sp_registrar_cliente(p_nombre, p_apellidos, p_telefono, p_correo, p_id_cliente);
    END registrar;

    PROCEDURE actualizar(
        p_id_cliente IN cliente.id_cliente%TYPE,
        p_nombre     IN cliente.nombre%TYPE,
        p_apellidos  IN cliente.apellidos%TYPE,
        p_telefono   IN cliente.telefono%TYPE,
        p_correo     IN cliente.correo%TYPE
    ) IS
    BEGIN
        sp_actualizar_cliente(p_id_cliente, p_nombre, p_apellidos, p_telefono, p_correo);
    END actualizar;

    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_listar_clientes(p_resultado);
    END listar;

    PROCEDURE desactivar(p_id_cliente IN cliente.id_cliente%TYPE) IS
    BEGIN
        sp_desactivar_cliente(p_id_cliente);
    END desactivar;

    FUNCTION esta_activo(p_id_cliente IN cliente.id_cliente%TYPE) RETURN NUMBER IS
    BEGIN
        RETURN fn_cliente_activo(p_id_cliente);
    END esta_activo;

    FUNCTION total_citas(p_id_cliente IN cliente.id_cliente%TYPE) RETURN NUMBER IS
    BEGIN
        RETURN fn_total_citas_cliente(p_id_cliente);
    END total_citas;

    FUNCTION contar_frecuentes(p_minimo IN NUMBER) RETURN NUMBER IS
        v_total NUMBER := 0;
    BEGIN
        FOR r IN c_clientes_activos LOOP
            IF r.citas_vigentes >= NVL(p_minimo, 0) THEN
                v_total := v_total + 1;
            END IF;
        END LOOP;
        RETURN v_total;
    END contar_frecuentes;

    PROCEDURE imprimir_resumen IS
        v_fila c_clientes_activos%ROWTYPE;
    BEGIN
        OPEN c_clientes_activos;
        LOOP
            FETCH c_clientes_activos INTO v_fila;
            EXIT WHEN c_clientes_activos%NOTFOUND;
            DBMS_OUTPUT.PUT_LINE('Cliente ' || v_fila.id_cliente || ' - ' ||
                                 v_fila.cliente || ' - citas vigentes: ' ||
                                 v_fila.citas_vigentes);
        END LOOP;
        DBMS_OUTPUT.PUT_LINE('Clientes activos: ' || c_clientes_activos%ROWCOUNT);
        CLOSE c_clientes_activos;
    EXCEPTION
        WHEN OTHERS THEN
            IF c_clientes_activos%ISOPEN THEN CLOSE c_clientes_activos; END IF;
            RAISE;
    END imprimir_resumen;
END pkg_clientes;
/

-- 2. PKG_TRABAJADORES
-- 2.1 PKG_TRABAJADORES: especificación
CREATE OR REPLACE PACKAGE pkg_trabajadores AS
    PROCEDURE registrar(
        p_nombre        IN trabajador.nombre%TYPE,
        p_apellidos     IN trabajador.apellidos%TYPE,
        p_telefono      IN trabajador.telefono%TYPE,
        p_correo        IN trabajador.correo%TYPE,
        p_id_trabajador OUT trabajador.id_trabajador%TYPE
    );
    PROCEDURE actualizar(
        p_id_trabajador IN trabajador.id_trabajador%TYPE,
        p_nombre        IN trabajador.nombre%TYPE,
        p_apellidos     IN trabajador.apellidos%TYPE,
        p_telefono      IN trabajador.telefono%TYPE,
        p_correo        IN trabajador.correo%TYPE
    );
    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE desactivar(p_id_trabajador IN trabajador.id_trabajador%TYPE);
    FUNCTION esta_activo(p_id_trabajador IN trabajador.id_trabajador%TYPE) RETURN NUMBER;
    FUNCTION total_citas(p_id_trabajador IN trabajador.id_trabajador%TYPE) RETURN NUMBER;
    FUNCTION total_servicios(p_id_trabajador IN trabajador.id_trabajador%TYPE) RETURN NUMBER;

    -- Cursor explicito con parametro: nombres de los servicios del trabajador.
    FUNCTION servicios_texto(p_id_trabajador IN trabajador.id_trabajador%TYPE) RETURN VARCHAR2;
    -- Cursor explicito (OPEN/FETCH/CLOSE): imprime los servicios del trabajador.
    PROCEDURE imprimir_servicios(p_id_trabajador IN trabajador.id_trabajador%TYPE);
END pkg_trabajadores;
/

-- 2.2 PKG_TRABAJADORES: cuerpo
CREATE OR REPLACE PACKAGE BODY pkg_trabajadores AS
    CURSOR c_servicios(p_id trabajador.id_trabajador%TYPE) IS
        SELECT s.id_servicio, s.nombre, s.precio, s.activo
        FROM trabajador_servicio ts
        JOIN servicio s ON s.id_servicio = ts.id_servicio
        WHERE ts.id_trabajador = p_id
        ORDER BY s.nombre;

    PROCEDURE registrar(
        p_nombre        IN trabajador.nombre%TYPE,
        p_apellidos     IN trabajador.apellidos%TYPE,
        p_telefono      IN trabajador.telefono%TYPE,
        p_correo        IN trabajador.correo%TYPE,
        p_id_trabajador OUT trabajador.id_trabajador%TYPE
    ) IS
    BEGIN
        sp_registrar_trabajador(p_nombre, p_apellidos, p_telefono, p_correo, p_id_trabajador);
    END registrar;

    PROCEDURE actualizar(
        p_id_trabajador IN trabajador.id_trabajador%TYPE,
        p_nombre        IN trabajador.nombre%TYPE,
        p_apellidos     IN trabajador.apellidos%TYPE,
        p_telefono      IN trabajador.telefono%TYPE,
        p_correo        IN trabajador.correo%TYPE
    ) IS
    BEGIN
        sp_actualizar_trabajador(p_id_trabajador, p_nombre, p_apellidos, p_telefono, p_correo);
    END actualizar;

    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_listar_trabajadores(p_resultado);
    END listar;

    PROCEDURE desactivar(p_id_trabajador IN trabajador.id_trabajador%TYPE) IS
    BEGIN
        sp_desactivar_trabajador(p_id_trabajador);
    END desactivar;

    FUNCTION esta_activo(p_id_trabajador IN trabajador.id_trabajador%TYPE) RETURN NUMBER IS
    BEGIN
        RETURN fn_trabajador_activo(p_id_trabajador);
    END esta_activo;

    FUNCTION total_citas(p_id_trabajador IN trabajador.id_trabajador%TYPE) RETURN NUMBER IS
    BEGIN
        RETURN fn_total_citas_trabajador(p_id_trabajador);
    END total_citas;

    FUNCTION total_servicios(p_id_trabajador IN trabajador.id_trabajador%TYPE) RETURN NUMBER IS
    BEGIN
        RETURN fn_total_servicios_trabajador(p_id_trabajador);
    END total_servicios;

    FUNCTION servicios_texto(p_id_trabajador IN trabajador.id_trabajador%TYPE) RETURN VARCHAR2 IS
        v_texto VARCHAR2(4000);
    BEGIN
        FOR r IN c_servicios(p_id_trabajador) LOOP
            IF r.activo = 'S' THEN
                IF v_texto IS NOT NULL THEN
                    v_texto := v_texto || ', ';
                END IF;
                v_texto := SUBSTR(v_texto || r.nombre, 1, 4000);
            END IF;
        END LOOP;
        RETURN v_texto;
    END servicios_texto;

    PROCEDURE imprimir_servicios(p_id_trabajador IN trabajador.id_trabajador%TYPE) IS
        v_fila c_servicios%ROWTYPE;
    BEGIN
        OPEN c_servicios(p_id_trabajador);
        LOOP
            FETCH c_servicios INTO v_fila;
            EXIT WHEN c_servicios%NOTFOUND;
            DBMS_OUTPUT.PUT_LINE('  ' || v_fila.nombre || ' - CRC ' ||
                                 TO_CHAR(v_fila.precio, 'FM999G999G990D00') ||
                                 CASE WHEN v_fila.activo = 'N' THEN ' (inactivo)' END);
        END LOOP;
        DBMS_OUTPUT.PUT_LINE('Servicios asignados al trabajador ' || p_id_trabajador ||
                             ': ' || c_servicios%ROWCOUNT);
        CLOSE c_servicios;
    EXCEPTION
        WHEN OTHERS THEN
            IF c_servicios%ISOPEN THEN CLOSE c_servicios; END IF;
            RAISE;
    END imprimir_servicios;
END pkg_trabajadores;
/

-- 3. PKG_SERVICIOS
-- 3.1 PKG_SERVICIOS: especificación
CREATE OR REPLACE PACKAGE pkg_servicios AS
    PROCEDURE registrar(
        p_nombre           IN servicio.nombre%TYPE,
        p_descripcion      IN servicio.descripcion%TYPE,
        p_duracion_minutos IN servicio.duracion_minutos%TYPE,
        p_precio           IN servicio.precio%TYPE,
        p_id_servicio      OUT servicio.id_servicio%TYPE
    );
    PROCEDURE actualizar(
        p_id_servicio      IN servicio.id_servicio%TYPE,
        p_nombre           IN servicio.nombre%TYPE,
        p_descripcion      IN servicio.descripcion%TYPE,
        p_duracion_minutos IN servicio.duracion_minutos%TYPE,
        p_precio           IN servicio.precio%TYPE
    );
    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE desactivar(p_id_servicio IN servicio.id_servicio%TYPE);
    FUNCTION esta_activo(p_id_servicio IN servicio.id_servicio%TYPE) RETURN NUMBER;
    FUNCTION obtener_precio(p_id_servicio IN servicio.id_servicio%TYPE) RETURN NUMBER;
    FUNCTION obtener_duracion(p_id_servicio IN servicio.id_servicio%TYPE) RETURN NUMBER;

    -- Cursor explicito: precio promedio de los servicios activos.
    FUNCTION precio_promedio_activos RETURN NUMBER;
    -- Cursor explicito: servicios activos que ningun trabajador activo puede realizar.
    FUNCTION contar_sin_trabajador RETURN NUMBER;
END pkg_servicios;
/

-- 3.2 PKG_SERVICIOS: cuerpo
CREATE OR REPLACE PACKAGE BODY pkg_servicios AS
    CURSOR c_activos IS
        SELECT id_servicio, nombre, precio
        FROM servicio
        WHERE activo = 'S'
        ORDER BY id_servicio;

    PROCEDURE registrar(
        p_nombre           IN servicio.nombre%TYPE,
        p_descripcion      IN servicio.descripcion%TYPE,
        p_duracion_minutos IN servicio.duracion_minutos%TYPE,
        p_precio           IN servicio.precio%TYPE,
        p_id_servicio      OUT servicio.id_servicio%TYPE
    ) IS
    BEGIN
        sp_registrar_servicio(p_nombre, p_descripcion, p_duracion_minutos, p_precio, p_id_servicio);
    END registrar;

    PROCEDURE actualizar(
        p_id_servicio      IN servicio.id_servicio%TYPE,
        p_nombre           IN servicio.nombre%TYPE,
        p_descripcion      IN servicio.descripcion%TYPE,
        p_duracion_minutos IN servicio.duracion_minutos%TYPE,
        p_precio           IN servicio.precio%TYPE
    ) IS
    BEGIN
        sp_actualizar_servicio(p_id_servicio, p_nombre, p_descripcion, p_duracion_minutos, p_precio);
    END actualizar;

    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_listar_servicios(p_resultado);
    END listar;

    PROCEDURE desactivar(p_id_servicio IN servicio.id_servicio%TYPE) IS
    BEGIN
        sp_desactivar_servicio(p_id_servicio);
    END desactivar;

    FUNCTION esta_activo(p_id_servicio IN servicio.id_servicio%TYPE) RETURN NUMBER IS
    BEGIN
        RETURN fn_servicio_activo(p_id_servicio);
    END esta_activo;

    FUNCTION obtener_precio(p_id_servicio IN servicio.id_servicio%TYPE) RETURN NUMBER IS
    BEGIN
        RETURN fn_precio_servicio(p_id_servicio);
    END obtener_precio;

    FUNCTION obtener_duracion(p_id_servicio IN servicio.id_servicio%TYPE) RETURN NUMBER IS
    BEGIN
        RETURN fn_duracion_servicio(p_id_servicio);
    END obtener_duracion;

    FUNCTION precio_promedio_activos RETURN NUMBER IS
        v_fila  c_activos%ROWTYPE;
        v_suma  NUMBER := 0;
        v_total NUMBER := 0;
    BEGIN
        OPEN c_activos;
        LOOP
            FETCH c_activos INTO v_fila;
            EXIT WHEN c_activos%NOTFOUND;
            v_suma := v_suma + v_fila.precio;
        END LOOP;
        v_total := c_activos%ROWCOUNT;
        CLOSE c_activos;

        IF v_total = 0 THEN
            RETURN NULL;
        END IF;
        RETURN ROUND(v_suma / v_total, 2);
    EXCEPTION
        WHEN OTHERS THEN
            IF c_activos%ISOPEN THEN CLOSE c_activos; END IF;
            RAISE;
    END precio_promedio_activos;

    FUNCTION contar_sin_trabajador RETURN NUMBER IS
        CURSOR c_trabajadores_activos(p_id servicio.id_servicio%TYPE) IS
            SELECT ts.id_trabajador
            FROM trabajador_servicio ts
            JOIN trabajador t ON t.id_trabajador = ts.id_trabajador
            WHERE ts.id_servicio = p_id
              AND t.activo = 'S';
        v_id_trabajador trabajador.id_trabajador%TYPE;
        v_total NUMBER := 0;
    BEGIN
        FOR s IN c_activos LOOP
            OPEN c_trabajadores_activos(s.id_servicio);
            FETCH c_trabajadores_activos INTO v_id_trabajador;
            IF c_trabajadores_activos%NOTFOUND THEN
                v_total := v_total + 1;
            END IF;
            CLOSE c_trabajadores_activos;
        END LOOP;
        RETURN v_total;
    EXCEPTION
        WHEN OTHERS THEN
            IF c_trabajadores_activos%ISOPEN THEN CLOSE c_trabajadores_activos; END IF;
            RAISE;
    END contar_sin_trabajador;
END pkg_servicios;
/

-- 4. PKG_HORARIOS
-- 4.1 PKG_HORARIOS: especificación
CREATE OR REPLACE PACKAGE pkg_horarios AS
    PROCEDURE registrar(
        p_id_trabajador IN horario_trabajador.id_trabajador%TYPE,
        p_inicio        IN DATE,
        p_fin           IN DATE,
        p_id_horario    OUT horario_trabajador.id_horario%TYPE
    );
    PROCEDURE actualizar(
        p_id_horario IN horario_trabajador.id_horario%TYPE,
        p_inicio     IN DATE,
        p_fin        IN DATE
    );
    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE eliminar(p_id_horario IN horario_trabajador.id_horario%TYPE);

    -- Cursor explicito con parametros: horarios del trabajador en esa fecha
    -- que siguen disponibles segun fn_disponibilidad_cita.
    FUNCTION horarios_libres(
        p_id_trabajador IN horario_trabajador.id_trabajador%TYPE,
        p_fecha         IN DATE
    ) RETURN NUMBER;
    -- Cursor explicito: minutos de horario programados en el intervalo [desde, hasta).
    FUNCTION minutos_programados(
        p_id_trabajador IN horario_trabajador.id_trabajador%TYPE,
        p_desde         IN DATE,
        p_hasta         IN DATE
    ) RETURN NUMBER;
END pkg_horarios;
/

-- 4.2 PKG_HORARIOS: cuerpo
CREATE OR REPLACE PACKAGE BODY pkg_horarios AS
    CURSOR c_horarios(
        p_id    horario_trabajador.id_trabajador%TYPE,
        p_desde DATE,
        p_hasta DATE
    ) IS
        SELECT id_horario, fecha_hora_inicio, fecha_hora_fin
        FROM horario_trabajador
        WHERE id_trabajador = p_id
          AND fecha_hora_inicio >= p_desde
          AND fecha_hora_inicio < p_hasta
        ORDER BY fecha_hora_inicio;

    PROCEDURE registrar(
        p_id_trabajador IN horario_trabajador.id_trabajador%TYPE,
        p_inicio        IN DATE,
        p_fin           IN DATE,
        p_id_horario    OUT horario_trabajador.id_horario%TYPE
    ) IS
    BEGIN
        sp_registrar_horario(p_id_trabajador, p_inicio, p_fin, p_id_horario);
    END registrar;

    PROCEDURE actualizar(
        p_id_horario IN horario_trabajador.id_horario%TYPE,
        p_inicio     IN DATE,
        p_fin        IN DATE
    ) IS
    BEGIN
        sp_actualizar_horario(p_id_horario, p_inicio, p_fin);
    END actualizar;

    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_listar_horarios(p_resultado);
    END listar;

    PROCEDURE eliminar(p_id_horario IN horario_trabajador.id_horario%TYPE) IS
    BEGIN
        sp_eliminar_horario(p_id_horario);
    END eliminar;

    FUNCTION horarios_libres(
        p_id_trabajador IN horario_trabajador.id_trabajador%TYPE,
        p_fecha         IN DATE
    ) RETURN NUMBER IS
        v_total NUMBER := 0;
    BEGIN
        FOR r IN c_horarios(p_id_trabajador, TRUNC(p_fecha), TRUNC(p_fecha) + 1) LOOP
            IF fn_disponibilidad_cita(r.id_horario, r.fecha_hora_inicio, r.fecha_hora_fin) = 1 THEN
                v_total := v_total + 1;
            END IF;
        END LOOP;
        RETURN v_total;
    END horarios_libres;

    FUNCTION minutos_programados(
        p_id_trabajador IN horario_trabajador.id_trabajador%TYPE,
        p_desde         IN DATE,
        p_hasta         IN DATE
    ) RETURN NUMBER IS
        v_fila    c_horarios%ROWTYPE;
        v_minutos NUMBER := 0;
    BEGIN
        IF p_desde IS NULL OR p_hasta IS NULL OR p_hasta <= p_desde THEN
            RAISE_APPLICATION_ERROR(-20100, 'Intervalo de fechas invalido');
        END IF;

        OPEN c_horarios(p_id_trabajador, p_desde, p_hasta);
        LOOP
            FETCH c_horarios INTO v_fila;
            EXIT WHEN c_horarios%NOTFOUND;
            v_minutos := v_minutos + ROUND((v_fila.fecha_hora_fin - v_fila.fecha_hora_inicio) * 1440);
        END LOOP;
        CLOSE c_horarios;
        RETURN v_minutos;
    EXCEPTION
        WHEN OTHERS THEN
            IF c_horarios%ISOPEN THEN CLOSE c_horarios; END IF;
            RAISE;
    END minutos_programados;
END pkg_horarios;
/

-- 5. PKG_ASIGNACIONES
-- 5.1 PKG_ASIGNACIONES: especificación
CREATE OR REPLACE PACKAGE pkg_asignaciones AS
    PROCEDURE asignar(
        p_id_trabajador IN trabajador_servicio.id_trabajador%TYPE,
        p_id_servicio   IN trabajador_servicio.id_servicio%TYPE
    );
    PROCEDURE quitar(
        p_id_trabajador IN trabajador_servicio.id_trabajador%TYPE,
        p_id_servicio   IN trabajador_servicio.id_servicio%TYPE
    );
    PROCEDURE actualizar(
        p_trabajador       IN trabajador_servicio.id_trabajador%TYPE,
        p_servicio         IN trabajador_servicio.id_servicio%TYPE,
        p_nuevo_trabajador IN trabajador_servicio.id_trabajador%TYPE,
        p_nuevo_servicio   IN trabajador_servicio.id_servicio%TYPE
    );
    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR);
    FUNCTION puede_realizar(
        p_id_trabajador IN trabajador_servicio.id_trabajador%TYPE,
        p_id_servicio   IN trabajador_servicio.id_servicio%TYPE
    ) RETURN NUMBER;

    -- Cursor explicito con parametro: trabajadores activos que realizan el servicio.
    FUNCTION trabajadores_para_servicio(p_id_servicio IN servicio.id_servicio%TYPE) RETURN NUMBER;
    -- Cursor explicito (OPEN/FETCH/CLOSE): imprime esos trabajadores.
    PROCEDURE imprimir_por_servicio(p_id_servicio IN servicio.id_servicio%TYPE);
END pkg_asignaciones;
/

-- 5.2 PKG_ASIGNACIONES: cuerpo
CREATE OR REPLACE PACKAGE BODY pkg_asignaciones AS
    CURSOR c_trabajadores(p_id servicio.id_servicio%TYPE) IS
        SELECT t.id_trabajador,
               t.nombre || ' ' || t.apellidos AS trabajador,
               ts.fecha_asignacion
        FROM trabajador_servicio ts
        JOIN trabajador t ON t.id_trabajador = ts.id_trabajador
        WHERE ts.id_servicio = p_id
          AND t.activo = 'S'
        ORDER BY t.id_trabajador;

    PROCEDURE asignar(
        p_id_trabajador IN trabajador_servicio.id_trabajador%TYPE,
        p_id_servicio   IN trabajador_servicio.id_servicio%TYPE
    ) IS
    BEGIN
        sp_asignar_servicio(p_id_trabajador, p_id_servicio);
    END asignar;

    PROCEDURE quitar(
        p_id_trabajador IN trabajador_servicio.id_trabajador%TYPE,
        p_id_servicio   IN trabajador_servicio.id_servicio%TYPE
    ) IS
    BEGIN
        sp_quitar_servicio(p_id_trabajador, p_id_servicio);
    END quitar;

    PROCEDURE actualizar(
        p_trabajador       IN trabajador_servicio.id_trabajador%TYPE,
        p_servicio         IN trabajador_servicio.id_servicio%TYPE,
        p_nuevo_trabajador IN trabajador_servicio.id_trabajador%TYPE,
        p_nuevo_servicio   IN trabajador_servicio.id_servicio%TYPE
    ) IS
    BEGIN
        sp_actualizar_asignacion(p_trabajador, p_servicio, p_nuevo_trabajador, p_nuevo_servicio);
    END actualizar;

    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_listar_asignaciones(p_resultado);
    END listar;

    FUNCTION puede_realizar(
        p_id_trabajador IN trabajador_servicio.id_trabajador%TYPE,
        p_id_servicio   IN trabajador_servicio.id_servicio%TYPE
    ) RETURN NUMBER IS
    BEGIN
        RETURN fn_validar_servicio_trabajador(p_id_trabajador, p_id_servicio);
    END puede_realizar;

    FUNCTION trabajadores_para_servicio(p_id_servicio IN servicio.id_servicio%TYPE) RETURN NUMBER IS
        v_total NUMBER := 0;
    BEGIN
        FOR r IN c_trabajadores(p_id_servicio) LOOP
            v_total := v_total + 1;
        END LOOP;
        RETURN v_total;
    END trabajadores_para_servicio;

    PROCEDURE imprimir_por_servicio(p_id_servicio IN servicio.id_servicio%TYPE) IS
        v_fila c_trabajadores%ROWTYPE;
    BEGIN
        OPEN c_trabajadores(p_id_servicio);
        LOOP
            FETCH c_trabajadores INTO v_fila;
            EXIT WHEN c_trabajadores%NOTFOUND;
            DBMS_OUTPUT.PUT_LINE('  Trabajador ' || v_fila.id_trabajador || ' - ' ||
                                 v_fila.trabajador || ' (asignado el ' ||
                                 TO_CHAR(v_fila.fecha_asignacion, 'DD/MM/YYYY') || ')');
        END LOOP;
        DBMS_OUTPUT.PUT_LINE('Trabajadores activos para el servicio ' || p_id_servicio ||
                             ': ' || c_trabajadores%ROWCOUNT);
        CLOSE c_trabajadores;
    EXCEPTION
        WHEN OTHERS THEN
            IF c_trabajadores%ISOPEN THEN CLOSE c_trabajadores; END IF;
            RAISE;
    END imprimir_por_servicio;
END pkg_asignaciones;
/

-- 6. PKG_ESTADOS
--    Se crea antes que PKG_CITAS porque este lo usa.
-- 6.1 PKG_ESTADOS: especificación
CREATE OR REPLACE PACKAGE pkg_estados AS
    -- Constantes publicas con los nombres de los estados de FRESHSEAT1.sql
    c_pendiente  CONSTANT estado_cita.nombre%TYPE := 'Pendiente';
    c_confirmada CONSTANT estado_cita.nombre%TYPE := 'Confirmada';
    c_completada CONSTANT estado_cita.nombre%TYPE := 'Completada';
    c_cancelada  CONSTANT estado_cita.nombre%TYPE := 'Cancelada';

    -- Cursor explicito PUBLICO: se declara aqui y se define en el cuerpo.
    CURSOR c_estados RETURN estado_cita%ROWTYPE;

    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR);
    FUNCTION obtener_nombre(p_id_estado IN estado_cita.id_estado%TYPE) RETURN VARCHAR2;
    PROCEDURE cambiar(p_id_cita IN cita.id_cita%TYPE, p_estado_nuevo IN VARCHAR2);
    FUNCTION transicion_valida(
        p_actual IN VARCHAR2,
        p_nuevo  IN VARCHAR2,
        p_inicio IN DATE
    ) RETURN NUMBER;

    -- Cursor explicito: id del estado a partir de su nombre (NULL si no existe).
    FUNCTION obtener_id(p_nombre IN VARCHAR2) RETURN NUMBER;
    -- Cursor explicito con parametro: cantidad de citas en el estado indicado.
    FUNCTION citas_en_estado(p_nombre IN VARCHAR2) RETURN NUMBER;
    -- Recorre el cursor publico c_estados e imprime el conteo por estado.
    PROCEDURE imprimir_conteo;
END pkg_estados;
/

-- 6.2 PKG_ESTADOS: cuerpo
CREATE OR REPLACE PACKAGE BODY pkg_estados AS
    CURSOR c_estados RETURN estado_cita%ROWTYPE IS
        SELECT id_estado, nombre
        FROM estado_cita
        ORDER BY id_estado;

    CURSOR c_por_nombre(p_nombre VARCHAR2) IS
        SELECT id_estado
        FROM estado_cita
        WHERE UPPER(nombre) = UPPER(TRIM(p_nombre));

    CURSOR c_citas(p_id_estado estado_cita.id_estado%TYPE) IS
        SELECT id_cita
        FROM cita
        WHERE id_estado = p_id_estado;

    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_listar_estados(p_resultado);
    END listar;

    FUNCTION obtener_nombre(p_id_estado IN estado_cita.id_estado%TYPE) RETURN VARCHAR2 IS
    BEGIN
        RETURN fn_nombre_estado(p_id_estado);
    END obtener_nombre;

    PROCEDURE cambiar(p_id_cita IN cita.id_cita%TYPE, p_estado_nuevo IN VARCHAR2) IS
    BEGIN
        sp_cambiar_estado_cita(p_id_cita, p_estado_nuevo);
    END cambiar;

    FUNCTION transicion_valida(
        p_actual IN VARCHAR2,
        p_nuevo  IN VARCHAR2,
        p_inicio IN DATE
    ) RETURN NUMBER IS
    BEGIN
        RETURN fn_validar_transicion_estado(p_actual, p_nuevo, p_inicio);
    END transicion_valida;

    FUNCTION obtener_id(p_nombre IN VARCHAR2) RETURN NUMBER IS
        v_id estado_cita.id_estado%TYPE;
    BEGIN
        OPEN c_por_nombre(p_nombre);
        FETCH c_por_nombre INTO v_id;
        IF c_por_nombre%NOTFOUND THEN
            v_id := NULL;
        END IF;
        CLOSE c_por_nombre;
        RETURN v_id;
    EXCEPTION
        WHEN OTHERS THEN
            IF c_por_nombre%ISOPEN THEN CLOSE c_por_nombre; END IF;
            RAISE;
    END obtener_id;

    FUNCTION citas_en_estado(p_nombre IN VARCHAR2) RETURN NUMBER IS
        v_id    estado_cita.id_estado%TYPE := obtener_id(p_nombre);
        v_total NUMBER := 0;
    BEGIN
        IF v_id IS NULL THEN
            RETURN 0;
        END IF;
        FOR r IN c_citas(v_id) LOOP
            v_total := v_total + 1;
        END LOOP;
        RETURN v_total;
    END citas_en_estado;

    PROCEDURE imprimir_conteo IS
    BEGIN
        FOR e IN c_estados LOOP
            DBMS_OUTPUT.PUT_LINE('  ' || RPAD(e.nombre, 12) || ': ' ||
                                 citas_en_estado(e.nombre) || ' cita(s)');
        END LOOP;
    END imprimir_conteo;
END pkg_estados;
/

-- 7. PKG_CITAS
-- 7.1 PKG_CITAS: especificación
CREATE OR REPLACE PACKAGE pkg_citas AS
    PROCEDURE registrar(
        p_id_cliente    IN cita.id_cliente%TYPE,
        p_id_horario    IN cita.id_horario%TYPE,
        p_id_servicio   IN cita.id_servicio%TYPE,
        p_fecha_inicio  IN DATE,
        p_observaciones IN cita.observaciones%TYPE,
        p_id_cita       OUT cita.id_cita%TYPE
    );
    PROCEDURE actualizar(
        p_id_cita       IN cita.id_cita%TYPE,
        p_id_horario    IN cita.id_horario%TYPE,
        p_id_servicio   IN cita.id_servicio%TYPE,
        p_fecha_inicio  IN DATE,
        p_observaciones IN cita.observaciones%TYPE
    );
    PROCEDURE cancelar(p_id_cita IN cita.id_cita%TYPE);
    PROCEDURE consultar(p_id_cita IN cita.id_cita%TYPE, p_resultado OUT SYS_REFCURSOR);
    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE imprimir_todas;
    FUNCTION disponible(
        p_id_horario      IN cita.id_horario%TYPE,
        p_inicio          IN DATE,
        p_fin             IN DATE,
        p_id_cita_excluir IN cita.id_cita%TYPE DEFAULT NULL
    ) RETURN NUMBER;
    FUNCTION calcular_fin(p_inicio IN DATE, p_id_servicio IN servicio.id_servicio%TYPE) RETURN DATE;

    -- Cursor explicito con parametro: citas no canceladas en una fecha.
    FUNCTION total_citas_dia(p_fecha IN DATE) RETURN NUMBER;
    -- Cursor explicito (OPEN/FETCH/CLOSE): agenda del dia ordenada por hora.
    PROCEDURE imprimir_agenda_dia(p_fecha IN DATE);
END pkg_citas;
/

-- 7.2 PKG_CITAS: cuerpo
CREATE OR REPLACE PACKAGE BODY pkg_citas AS
    CURSOR c_agenda(p_fecha DATE) IS
        SELECT id_cita, cliente, trabajador, servicio, estado, fecha_hora_inicio, fecha_hora_fin
        FROM vw_citas_detalle
        WHERE fecha_hora_inicio >= TRUNC(p_fecha)
          AND fecha_hora_inicio < TRUNC(p_fecha) + 1
          AND estado <> pkg_estados.c_cancelada
        ORDER BY fecha_hora_inicio, id_cita;

    PROCEDURE registrar(
        p_id_cliente    IN cita.id_cliente%TYPE,
        p_id_horario    IN cita.id_horario%TYPE,
        p_id_servicio   IN cita.id_servicio%TYPE,
        p_fecha_inicio  IN DATE,
        p_observaciones IN cita.observaciones%TYPE,
        p_id_cita       OUT cita.id_cita%TYPE
    ) IS
    BEGIN
        sp_registrar_cita(p_id_cliente, p_id_horario, p_id_servicio,
                          p_fecha_inicio, p_observaciones, p_id_cita);
    END registrar;

    PROCEDURE actualizar(
        p_id_cita       IN cita.id_cita%TYPE,
        p_id_horario    IN cita.id_horario%TYPE,
        p_id_servicio   IN cita.id_servicio%TYPE,
        p_fecha_inicio  IN DATE,
        p_observaciones IN cita.observaciones%TYPE
    ) IS
    BEGIN
        sp_actualizar_cita(p_id_cita, p_id_horario, p_id_servicio, p_fecha_inicio, p_observaciones);
    END actualizar;

    PROCEDURE cancelar(p_id_cita IN cita.id_cita%TYPE) IS
    BEGIN
        sp_cancelar_cita(p_id_cita);
    END cancelar;

    PROCEDURE consultar(p_id_cita IN cita.id_cita%TYPE, p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_consultar_cita(p_id_cita, p_resultado);
    END consultar;

    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_listar_citas_web(p_resultado);
    END listar;

    PROCEDURE imprimir_todas IS
    BEGIN
        sp_listar_citas;
    END imprimir_todas;

    FUNCTION disponible(
        p_id_horario      IN cita.id_horario%TYPE,
        p_inicio          IN DATE,
        p_fin             IN DATE,
        p_id_cita_excluir IN cita.id_cita%TYPE DEFAULT NULL
    ) RETURN NUMBER IS
    BEGIN
        RETURN fn_disponibilidad_cita(p_id_horario, p_inicio, p_fin, p_id_cita_excluir);
    END disponible;

    FUNCTION calcular_fin(p_inicio IN DATE, p_id_servicio IN servicio.id_servicio%TYPE) RETURN DATE IS
    BEGIN
        RETURN fn_calcular_fin_cita(p_inicio, p_id_servicio);
    END calcular_fin;

    FUNCTION total_citas_dia(p_fecha IN DATE) RETURN NUMBER IS
        v_total NUMBER := 0;
    BEGIN
        FOR r IN c_agenda(p_fecha) LOOP
            v_total := v_total + 1;
        END LOOP;
        RETURN v_total;
    END total_citas_dia;

    PROCEDURE imprimir_agenda_dia(p_fecha IN DATE) IS
        v_fila c_agenda%ROWTYPE;
    BEGIN
        DBMS_OUTPUT.PUT_LINE('Agenda del ' || TO_CHAR(p_fecha, 'DD/MM/YYYY'));
        OPEN c_agenda(p_fecha);
        LOOP
            FETCH c_agenda INTO v_fila;
            EXIT WHEN c_agenda%NOTFOUND;
            DBMS_OUTPUT.PUT_LINE('  ' || TO_CHAR(v_fila.fecha_hora_inicio, 'HH24:MI') || '-' ||
                                 TO_CHAR(v_fila.fecha_hora_fin, 'HH24:MI') || ' | Cita ' ||
                                 v_fila.id_cita || ' | ' || v_fila.cliente || ' | ' ||
                                 v_fila.trabajador || ' | ' || v_fila.servicio || ' | ' ||
                                 v_fila.estado);
        END LOOP;
        DBMS_OUTPUT.PUT_LINE('Total de citas: ' || c_agenda%ROWCOUNT);
        CLOSE c_agenda;
    EXCEPTION
        WHEN OTHERS THEN
            IF c_agenda%ISOPEN THEN CLOSE c_agenda; END IF;
            RAISE;
    END imprimir_agenda_dia;
END pkg_citas;
/

-- 8. PKG_HISTORIAL
-- 8.1 PKG_HISTORIAL: especificación
CREATE OR REPLACE PACKAGE pkg_historial AS
    PROCEDURE registrar(
        p_id_cita         IN historial_cita.id_cita%TYPE,
        p_estado_anterior IN historial_cita.id_estado_anterior%TYPE,
        p_estado_nuevo    IN historial_cita.id_estado_nuevo%TYPE,
        p_descripcion     IN historial_cita.descripcion%TYPE
    );
    PROCEDURE consultar(p_id_cita IN historial_cita.id_cita%TYPE);
    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR);

    -- Cursor explicito con parametro: cantidad de cambios registrados de una cita.
    FUNCTION total_cambios(p_id_cita IN historial_cita.id_cita%TYPE) RETURN NUMBER;
    -- Cursor explicito: nombre del estado del cambio mas reciente (NULL si no hay).
    FUNCTION ultimo_estado(p_id_cita IN historial_cita.id_cita%TYPE) RETURN VARCHAR2;
END pkg_historial;
/

-- 8.2 PKG_HISTORIAL: cuerpo
CREATE OR REPLACE PACKAGE BODY pkg_historial AS
    CURSOR c_cambios(p_id historial_cita.id_cita%TYPE) IS
        SELECT h.id_historial, h.fecha_cambio, e.nombre AS estado_nuevo
        FROM historial_cita h
        JOIN estado_cita e ON e.id_estado = h.id_estado_nuevo
        WHERE h.id_cita = p_id
        ORDER BY h.fecha_cambio DESC, h.id_historial DESC;

    PROCEDURE registrar(
        p_id_cita         IN historial_cita.id_cita%TYPE,
        p_estado_anterior IN historial_cita.id_estado_anterior%TYPE,
        p_estado_nuevo    IN historial_cita.id_estado_nuevo%TYPE,
        p_descripcion     IN historial_cita.descripcion%TYPE
    ) IS
    BEGIN
        sp_registrar_historial(p_id_cita, p_estado_anterior, p_estado_nuevo, p_descripcion);
    END registrar;

    PROCEDURE consultar(p_id_cita IN historial_cita.id_cita%TYPE) IS
    BEGIN
        sp_consultar_historial(p_id_cita);
    END consultar;

    PROCEDURE listar(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_listar_historial_web(p_resultado);
    END listar;

    FUNCTION total_cambios(p_id_cita IN historial_cita.id_cita%TYPE) RETURN NUMBER IS
        v_total NUMBER := 0;
    BEGIN
        FOR r IN c_cambios(p_id_cita) LOOP
            v_total := v_total + 1;
        END LOOP;
        RETURN v_total;
    END total_cambios;

    FUNCTION ultimo_estado(p_id_cita IN historial_cita.id_cita%TYPE) RETURN VARCHAR2 IS
        v_fila c_cambios%ROWTYPE;
        v_estado estado_cita.nombre%TYPE;
    BEGIN
        OPEN c_cambios(p_id_cita);
        FETCH c_cambios INTO v_fila;
        IF c_cambios%FOUND THEN
            v_estado := v_fila.estado_nuevo;
        END IF;
        CLOSE c_cambios;
        RETURN v_estado;
    EXCEPTION
        WHEN OTHERS THEN
            IF c_cambios%ISOPEN THEN CLOSE c_cambios; END IF;
            RAISE;
    END ultimo_estado;
END pkg_historial;
/

-- 9. PKG_REPORTES
-- 9.1 PKG_REPORTES: especificación
CREATE OR REPLACE PACKAGE pkg_reportes AS
    -- Consume un valor de seq_reporte_freshseat (no se puede deshacer).
    PROCEDURE generar_folio(p_folio OUT NUMBER);
    PROCEDURE ingresos(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE servicios(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE trabajadores(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE clientes(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE estados(p_resultado OUT SYS_REFCURSOR);
    FUNCTION total_ingresos(p_desde IN DATE, p_hasta IN DATE) RETURN NUMBER;

    -- Cursor explicito: suma los ingresos de todos los meses de vw_ingresos_mensuales.
    FUNCTION ingresos_acumulados RETURN NUMBER;
    -- Cursor explicito: servicio con mas citas no canceladas (NULL si no hay citas).
    FUNCTION servicio_mas_solicitado RETURN VARCHAR2;
    -- Cursor explicito (OPEN/FETCH/CLOSE): imprime los ingresos mes a mes.
    PROCEDURE imprimir_ingresos_mensuales;
END pkg_reportes;
/

-- 9.2 PKG_REPORTES: cuerpo
CREATE OR REPLACE PACKAGE BODY pkg_reportes AS
    CURSOR c_ingresos IS
        SELECT mes, total_citas, total_ingresos
        FROM vw_ingresos_mensuales
        ORDER BY mes;

    CURSOR c_populares IS
        SELECT servicio, total_citas
        FROM vw_servicios_populares
        WHERE total_citas > 0
        ORDER BY total_citas DESC, servicio, id_servicio;

    PROCEDURE generar_folio(p_folio OUT NUMBER) IS
    BEGIN
        sp_generar_folio_reporte(p_folio);
    END generar_folio;

    PROCEDURE ingresos(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_reporte_ingresos(p_resultado);
    END ingresos;

    PROCEDURE servicios(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_reporte_servicios(p_resultado);
    END servicios;

    PROCEDURE trabajadores(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_reporte_trabajadores(p_resultado);
    END trabajadores;

    PROCEDURE clientes(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_reporte_clientes(p_resultado);
    END clientes;

    PROCEDURE estados(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        sp_reporte_estados(p_resultado);
    END estados;

    FUNCTION total_ingresos(p_desde IN DATE, p_hasta IN DATE) RETURN NUMBER IS
    BEGIN
        RETURN fn_total_ingresos(p_desde, p_hasta);
    END total_ingresos;

    FUNCTION ingresos_acumulados RETURN NUMBER IS
        v_total NUMBER := 0;
    BEGIN
        FOR r IN c_ingresos LOOP
            v_total := v_total + NVL(r.total_ingresos, 0);
        END LOOP;
        RETURN v_total;
    END ingresos_acumulados;

    FUNCTION servicio_mas_solicitado RETURN VARCHAR2 IS
        v_fila c_populares%ROWTYPE;
        v_servicio servicio.nombre%TYPE;
    BEGIN
        OPEN c_populares;
        FETCH c_populares INTO v_fila;
        IF c_populares%FOUND THEN
            v_servicio := v_fila.servicio;
        END IF;
        CLOSE c_populares;
        RETURN v_servicio;
    EXCEPTION
        WHEN OTHERS THEN
            IF c_populares%ISOPEN THEN CLOSE c_populares; END IF;
            RAISE;
    END servicio_mas_solicitado;

    PROCEDURE imprimir_ingresos_mensuales IS
        v_fila c_ingresos%ROWTYPE;
    BEGIN
        OPEN c_ingresos;
        LOOP
            FETCH c_ingresos INTO v_fila;
            EXIT WHEN c_ingresos%NOTFOUND;
            DBMS_OUTPUT.PUT_LINE('  ' || TO_CHAR(v_fila.mes, 'YYYY-MM') || ' | ' ||
                                 v_fila.total_citas || ' cita(s) | CRC ' ||
                                 TO_CHAR(v_fila.total_ingresos, 'FM999G999G990D00'));
        END LOOP;
        IF c_ingresos%ROWCOUNT = 0 THEN
            DBMS_OUTPUT.PUT_LINE('  No hay citas completadas todavia.');
        END IF;
        CLOSE c_ingresos;
    EXCEPTION
        WHEN OTHERS THEN
            IF c_ingresos%ISOPEN THEN CLOSE c_ingresos; END IF;
            RAISE;
    END imprimir_ingresos_mensuales;
END pkg_reportes;
/

-- 10. PKG_VALIDACIONES
-- 10.1 PKG_VALIDACIONES: especificación
CREATE OR REPLACE PACKAGE pkg_validaciones AS
    FUNCTION correo_valido(p_correo IN VARCHAR2) RETURN NUMBER;
    -- 1 si el telefono tiene entre 8 y 20 caracteres: digitos, espacios, guiones y un + inicial opcional.
    FUNCTION telefono_valido(p_telefono IN VARCHAR2) RETURN NUMBER;
    -- 1 si la fecha es posterior al momento actual.
    FUNCTION fecha_futura(p_fecha IN DATE) RETURN NUMBER;

    -- Cursor explicito: 1 si el correo ya lo usa algun cliente o trabajador.
    FUNCTION correo_en_uso(p_correo IN VARCHAR2) RETURN NUMBER;
    -- Cursor explicito: citas Pendiente/Confirmada cuyo cliente o servicio esta inactivo.
    FUNCTION contar_citas_inconsistentes RETURN NUMBER;
    -- Cursor explicito (OPEN/FETCH/CLOSE): imprime esas citas para revisarlas.
    PROCEDURE imprimir_citas_inconsistentes;
END pkg_validaciones;
/

-- 10.2 PKG_VALIDACIONES: cuerpo
CREATE OR REPLACE PACKAGE BODY pkg_validaciones AS
    CURSOR c_correo(p_correo VARCHAR2) IS
        SELECT 'CLIENTE' AS origen FROM cliente WHERE UPPER(correo) = UPPER(TRIM(p_correo))
        UNION ALL
        SELECT 'TRABAJADOR' FROM trabajador WHERE UPPER(correo) = UPPER(TRIM(p_correo));

    CURSOR c_inconsistentes IS
        SELECT c.id_cita, e.nombre AS estado,
               cl.nombre || ' ' || cl.apellidos AS cliente, cl.activo AS cliente_activo,
               s.nombre AS servicio, s.activo AS servicio_activo
        FROM cita c
        JOIN estado_cita e ON e.id_estado = c.id_estado
        JOIN cliente cl    ON cl.id_cliente = c.id_cliente
        JOIN servicio s    ON s.id_servicio = c.id_servicio
        WHERE e.nombre IN ('Pendiente', 'Confirmada')
          AND (cl.activo = 'N' OR s.activo = 'N')
        ORDER BY c.id_cita;

    FUNCTION correo_valido(p_correo IN VARCHAR2) RETURN NUMBER IS
    BEGIN
        RETURN fn_validar_correo(p_correo);
    END correo_valido;

    FUNCTION telefono_valido(p_telefono IN VARCHAR2) RETURN NUMBER IS
    BEGIN
        IF p_telefono IS NOT NULL
           AND REGEXP_LIKE(TRIM(p_telefono), '^\+?[0-9][0-9 -]{6,18}[0-9]$') THEN
            RETURN 1;
        END IF;
        RETURN 0;
    END telefono_valido;

    FUNCTION fecha_futura(p_fecha IN DATE) RETURN NUMBER IS
    BEGIN
        IF p_fecha IS NOT NULL AND p_fecha > SYSDATE THEN
            RETURN 1;
        END IF;
        RETURN 0;
    END fecha_futura;

    FUNCTION correo_en_uso(p_correo IN VARCHAR2) RETURN NUMBER IS
        v_origen VARCHAR2(10);
        v_resultado NUMBER := 0;
    BEGIN
        IF p_correo IS NULL THEN
            RETURN 0;
        END IF;
        OPEN c_correo(p_correo);
        FETCH c_correo INTO v_origen;
        IF c_correo%FOUND THEN
            v_resultado := 1;
        END IF;
        CLOSE c_correo;
        RETURN v_resultado;
    EXCEPTION
        WHEN OTHERS THEN
            IF c_correo%ISOPEN THEN CLOSE c_correo; END IF;
            RAISE;
    END correo_en_uso;

    FUNCTION contar_citas_inconsistentes RETURN NUMBER IS
        v_total NUMBER := 0;
    BEGIN
        FOR r IN c_inconsistentes LOOP
            v_total := v_total + 1;
        END LOOP;
        RETURN v_total;
    END contar_citas_inconsistentes;

    PROCEDURE imprimir_citas_inconsistentes IS
        v_fila c_inconsistentes%ROWTYPE;
    BEGIN
        OPEN c_inconsistentes;
        LOOP
            FETCH c_inconsistentes INTO v_fila;
            EXIT WHEN c_inconsistentes%NOTFOUND;
            DBMS_OUTPUT.PUT_LINE('  Cita ' || v_fila.id_cita || ' (' || v_fila.estado || ')' ||
                CASE WHEN v_fila.cliente_activo = 'N' THEN ' | cliente inactivo: ' || v_fila.cliente END ||
                CASE WHEN v_fila.servicio_activo = 'N' THEN ' | servicio inactivo: ' || v_fila.servicio END);
        END LOOP;
        DBMS_OUTPUT.PUT_LINE('Citas a revisar: ' || c_inconsistentes%ROWCOUNT);
        CLOSE c_inconsistentes;
    EXCEPTION
        WHEN OTHERS THEN
            IF c_inconsistentes%ISOPEN THEN CLOSE c_inconsistentes; END IF;
            RAISE;
    END imprimir_citas_inconsistentes;
END pkg_validaciones;
/
