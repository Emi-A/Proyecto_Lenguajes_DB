-- FreshSeat | Bloque 9 | Inventario complementario al diccionario de datos
-- Ejecutar con F5 conectado como FRESHSEAT. Solo consultas; no modifica objetos.
SET PAGESIZE 100
SET LINESIZE 220
PROMPT === ESQUEMA ACTUAL ===
SELECT USER AS esquema FROM dual;
PROMPT === INVENTARIO DE OBJETOS ===
SELECT object_type, COUNT(*) AS total,
       SUM(CASE WHEN status = 'VALID' THEN 1 ELSE 0 END) AS validos
FROM user_objects
WHERE object_type IN ('TABLE','VIEW','PROCEDURE','FUNCTION','PACKAGE','PACKAGE BODY','TRIGGER','SEQUENCE','INDEX')
GROUP BY object_type ORDER BY object_type;
PROMPT === OBJETOS Y ESTADO ===
SELECT object_type, object_name, status FROM user_objects
WHERE object_type IN ('TABLE','VIEW','PROCEDURE','FUNCTION','PACKAGE','PACKAGE BODY','TRIGGER','SEQUENCE','INDEX')
ORDER BY object_type, object_name;
PROMPT === COLUMNAS DE TABLAS ===
SELECT c.table_name, c.column_id, c.column_name, c.data_type,
       c.data_length, c.char_length, c.data_precision, c.data_scale, c.nullable
FROM user_tab_columns c JOIN user_tables t ON t.table_name = c.table_name
ORDER BY c.table_name,c.column_id;
PROMPT === RESTRICCIONES Y COLUMNAS ===
SELECT c.table_name,c.constraint_name,c.constraint_type,cc.position,cc.column_name,
       r.table_name AS tabla_referenciada,c.status
FROM user_constraints c LEFT JOIN user_cons_columns cc ON c.constraint_name=cc.constraint_name
LEFT JOIN user_constraints r ON c.r_owner=USER AND c.r_constraint_name=r.constraint_name
ORDER BY c.table_name,c.constraint_name,cc.position;
PROMPT === PARAMETROS DE PROCEDIMIENTOS Y FUNCIONES ===
SELECT package_name,object_name,overload,position,argument_name,in_out,data_type
FROM user_arguments WHERE data_level=0
ORDER BY package_name,object_name,overload,sequence;
PROMPT === PARAMETROS REF CURSOR (NO EQUIVALE AL TOTAL DE CURSORES) ===
SELECT package_name,object_name,argument_name,in_out FROM user_arguments
WHERE data_type='REF CURSOR' AND data_level=0 ORDER BY package_name,object_name,position;
PROMPT === SECUENCIAS ===
SELECT sequence_name,increment_by,min_value,max_value,cache_size FROM user_sequences ORDER BY sequence_name;
PROMPT === OBJETOS INVALIDOS ===
SELECT object_type,object_name,status FROM user_objects WHERE status <> 'VALID' ORDER BY object_type,object_name;
PROMPT === ERRORES DE COMPILACION ===
SELECT name,type,line,position,text FROM user_errors WHERE attribute='ERROR' ORDER BY name,type,sequence;
