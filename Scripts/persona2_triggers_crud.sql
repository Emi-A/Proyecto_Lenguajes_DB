SET SERVEROUTPUT ON
-- Persona 2 - Alejandro Sibaja

-- 1. Normalizar correo de clientes
CREATE OR REPLACE TRIGGER trg_cliente_correo
BEFORE INSERT OR UPDATE OF correo ON cliente
FOR EACH ROW
BEGIN
    :NEW.correo := LOWER(TRIM(:NEW.correo));
END;
/

-- 2. Normalizar correo de trabajadores
CREATE OR REPLACE TRIGGER trg_trabajador_correo
BEFORE INSERT OR UPDATE OF correo ON trabajador
FOR EACH ROW
BEGIN
    :NEW.correo := LOWER(TRIM(:NEW.correo));
END;
/

-- 3. Validar precio y duracion del servicio
CREATE OR REPLACE TRIGGER trg_validar_servicio
BEFORE INSERT OR UPDATE ON servicio
FOR EACH ROW
BEGIN
    IF :NEW.precio IS NULL OR :NEW.precio < 0 OR
       :NEW.duracion_minutos IS NULL OR :NEW.duracion_minutos <= 0 THEN
        RAISE_APPLICATION_ERROR(-20201, 'Precio o duracion incorrectos');
    END IF;
END;
/

-- 4. Proteger los estados utilizados por la agenda
CREATE OR REPLACE TRIGGER trg_proteger_estado
BEFORE UPDATE OR DELETE ON estado_cita
FOR EACH ROW
BEGIN
    IF :OLD.nombre IN ('Pendiente','Confirmada','Completada','Cancelada') THEN
        IF DELETING THEN
            RAISE_APPLICATION_ERROR(-20202, 'No se puede eliminar un estado del sistema');
        ELSIF :NEW.nombre IS NULL OR :NEW.nombre <> :OLD.nombre THEN
            RAISE_APPLICATION_ERROR(-20202, 'No se puede cambiar un estado del sistema');
        END IF;
    END IF;
END;
/

-- 5. Proteger historial automatico y datos originales
CREATE OR REPLACE TRIGGER trg_proteger_historial
BEFORE UPDATE OR DELETE ON historial_cita
FOR EACH ROW
BEGIN
    IF NVL(SUBSTR(:OLD.descripcion,1,6),'X') <> 'NOTA: ' OR
       :OLD.id_estado_anterior IS NULL OR :OLD.id_estado_anterior <> :OLD.id_estado_nuevo THEN
        RAISE_APPLICATION_ERROR(-20203, 'El historial automatico no se puede modificar ni eliminar');
    END IF;
    IF UPDATING THEN
        IF :NEW.id_historial IS NULL OR :NEW.id_historial <> :OLD.id_historial OR
           :NEW.id_cita IS NULL OR :NEW.id_cita <> :OLD.id_cita OR
           :NEW.id_estado_anterior IS NULL OR :NEW.id_estado_anterior <> :OLD.id_estado_anterior OR
           :NEW.id_estado_nuevo IS NULL OR :NEW.id_estado_nuevo <> :OLD.id_estado_nuevo OR
           :NEW.fecha_cambio IS NULL OR :NEW.fecha_cambio <> :OLD.fecha_cambio OR
           NVL(SUBSTR(:NEW.descripcion,1,6),'X') <> 'NOTA: ' OR
           TRIM(SUBSTR(:NEW.descripcion,7)) IS NULL THEN
            RAISE_APPLICATION_ERROR(-20203, 'Solo se puede editar el texto de la nota');
        END IF;
    END IF;
END;
/

-- CRUD estados
CREATE OR REPLACE PROCEDURE sp_registrar_estado (
    p_nombre IN VARCHAR2,
    p_id OUT NUMBER
) AS
BEGIN
    IF TRIM(p_nombre) IS NULL OR LENGTH(TRIM(p_nombre)) > 30 THEN
        RAISE_APPLICATION_ERROR(-20204, 'Nombre de estado invalido');
    END IF;
    INSERT INTO estado_cita(nombre)
    VALUES (TRIM(p_nombre))
    RETURNING id_estado INTO p_id;
END;
/

CREATE OR REPLACE PROCEDURE sp_actualizar_estado (
    p_id IN NUMBER,
    p_nombre IN VARCHAR2
) AS
BEGIN
    IF TRIM(p_nombre) IS NULL OR LENGTH(TRIM(p_nombre)) > 30 THEN
        RAISE_APPLICATION_ERROR(-20204, 'Nombre de estado invalido');
    END IF;
    UPDATE estado_cita SET nombre = TRIM(p_nombre) WHERE id_estado = p_id;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20205, 'Estado inexistente');
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_eliminar_estado (
    p_id IN NUMBER
) AS
    v_cantidad NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cantidad
    FROM cita
    WHERE id_estado = p_id;
    IF v_cantidad > 0 THEN
        RAISE_APPLICATION_ERROR(-20206, 'Estado utilizado en citas');
    END IF;
    SELECT COUNT(*) INTO v_cantidad
    FROM historial_cita
    WHERE id_estado_anterior = p_id OR id_estado_nuevo = p_id;
    IF v_cantidad > 0 THEN
        RAISE_APPLICATION_ERROR(-20206, 'Estado utilizado en historial');
    END IF;
    DELETE FROM estado_cita WHERE id_estado = p_id;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20205, 'Estado inexistente');
    END IF;
END;
/

-- CRUD historial
CREATE OR REPLACE PROCEDURE sp_registrar_nota_historial (
    p_id_cita IN NUMBER,
    p_texto IN VARCHAR2,
    p_id OUT NUMBER
) AS
    v_estado cita.id_estado%TYPE;
BEGIN
    IF TRIM(p_texto) IS NULL OR LENGTH(TRIM(p_texto)) > 244 THEN
        RAISE_APPLICATION_ERROR(-20207, 'Nota invalida: maximo 244 caracteres');
    END IF;
    SELECT id_estado INTO v_estado
    FROM cita
    WHERE id_cita = p_id_cita
    FOR UPDATE;
    INSERT INTO historial_cita(id_cita,id_estado_anterior,id_estado_nuevo,descripcion)
    VALUES (p_id_cita, v_estado, v_estado, 'NOTA: ' || TRIM(p_texto))
    RETURNING id_historial INTO p_id;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20208, 'Cita inexistente');
END;
/

CREATE OR REPLACE PROCEDURE sp_actualizar_nota_historial (
    p_id IN NUMBER,
    p_texto IN VARCHAR2
) AS
BEGIN
    IF TRIM(p_texto) IS NULL OR LENGTH(TRIM(p_texto)) > 244 THEN
        RAISE_APPLICATION_ERROR(-20207, 'Nota invalida: maximo 244 caracteres');
    END IF;
    UPDATE historial_cita SET descripcion = 'NOTA: ' || TRIM(p_texto) WHERE id_historial = p_id;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20209, 'Historial inexistente');
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_eliminar_nota_historial (
    p_id IN NUMBER
) AS
BEGIN
    DELETE FROM historial_cita WHERE id_historial = p_id;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20209, 'Historial inexistente');
    END IF;
END;
/

-- Validar compilacion
SELECT object_name, object_type, status
FROM user_objects
WHERE object_name IN (
    'TRG_CLIENTE_CORREO',
    'TRG_TRABAJADOR_CORREO',
    'TRG_VALIDAR_SERVICIO',
    'TRG_PROTEGER_ESTADO',
    'TRG_PROTEGER_HISTORIAL',
    'SP_REGISTRAR_ESTADO',
    'SP_ACTUALIZAR_ESTADO',
    'SP_ELIMINAR_ESTADO',
    'SP_REGISTRAR_NOTA_HISTORIAL',
    'SP_ACTUALIZAR_NOTA_HISTORIAL',
    'SP_ELIMINAR_NOTA_HISTORIAL'
)
ORDER BY object_type, object_name;
SELECT name, line, position, text
FROM user_errors
WHERE name IN (
    'TRG_CLIENTE_CORREO',
    'TRG_TRABAJADOR_CORREO',
    'TRG_VALIDAR_SERVICIO',
    'TRG_PROTEGER_ESTADO',
    'TRG_PROTEGER_HISTORIAL',
    'SP_REGISTRAR_ESTADO',
    'SP_ACTUALIZAR_ESTADO',
    'SP_ELIMINAR_ESTADO',
    'SP_REGISTRAR_NOTA_HISTORIAL',
    'SP_ACTUALIZAR_NOTA_HISTORIAL',
    'SP_ELIMINAR_NOTA_HISTORIAL'
)
ORDER BY name, sequence;
