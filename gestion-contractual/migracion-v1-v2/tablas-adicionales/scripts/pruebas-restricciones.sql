-- Pruebas de las restricciones de las tablas migracion_* con datos ficticios (solo en el contenedor local).
-- Cada caso corre en un bloque que captura el error; no hay DELETE.
\set ON_ERROR_STOP 1
SET search_path TO gestion_contractual;

INSERT INTO contrato_general (vigencia_id, unidad_ejecutora_id, consecutivo_elaboracion)
VALUES (2023, 6818, 'PRUEBA-421') RETURNING id AS contrato_id \gset

INSERT INTO migracion_lote (nombre, fuente, usuario) VALUES ('ensayo-local', 'datos ficticios', current_user)
RETURNING id AS lote_id \gset

INSERT INTO migracion_correspondencia (migracion_lote_id, tabla_origen, llave_origen, tabla_destino, id_destino, contrato_general_id)
VALUES (:lote_id, 'argo.contrato_general', '123|2023', 'contrato_general', :contrato_id, :contrato_id);

INSERT INTO migracion_homologacion (tabla_origen, valor_origen, descripcion_origen, columna_destino, tipo_parametro_id, valor_destino)
VALUES ('argo.contrato_general.unidad_ejecutora', '1', 'Rectoría', 'contrato_general.unidad_ejecutora_id', 146, 6818);

INSERT INTO migracion_registro_legado (migracion_lote_id, tabla_origen, llave_origen, contrato_general_id, motivo, datos_origen)
VALUES (:lote_id, 'argo.lugar_ejecucion', '77', :contrato_id, 'SIN_CORRESPONDENCIA',
        '{"id": 77, "direccion": "Cra 7 # 40-53", "sede": "CENTRAL", "dependencia": "OATI", "ciudad": 96}');

\echo '--- Filas válidas'
SELECT 'migracion_lote' AS tabla, count(*) FROM migracion_lote
UNION ALL SELECT 'migracion_correspondencia', count(*) FROM migracion_correspondencia
UNION ALL SELECT 'migracion_homologacion', count(*) FROM migracion_homologacion
UNION ALL SELECT 'migracion_registro_legado', count(*) FROM migracion_registro_legado;

\echo '--- Columnas que cubre cada UNIQUE'
SELECT c.relname AS tabla, k.conname AS restriccion, pg_get_constraintdef(k.oid) AS columnas
FROM pg_constraint k JOIN pg_class c ON c.oid = k.conrelid
WHERE k.contype = 'u' AND c.relname LIKE 'migracion_%' ORDER BY 1;

CREATE TEMP TABLE resultado (n int, caso text, esperado text, obtenido text);
DO $$
DECLARE
    -- {caso, esperado, sentencia}
    casos text[][] := ARRAY[
      ['UQ correspondencia: duplicado exacto (tabla_origen, llave_origen, tabla_destino)', 'RECHAZADO',
       $q$INSERT INTO migracion_correspondencia (migracion_lote_id, tabla_origen, llave_origen, tabla_destino, id_destino) VALUES ((SELECT min(id) FROM migracion_lote), 'argo.contrato_general', '123|2023', 'contrato_general', 99)$q$],
      ['UQ correspondencia: misma llave, otra tabla_destino (cubre tabla_destino)', 'ACEPTADO',
       $q$INSERT INTO migracion_correspondencia (migracion_lote_id, tabla_origen, llave_origen, tabla_destino, id_destino) VALUES ((SELECT min(id) FROM migracion_lote), 'argo.contrato_general', '123|2023', 'supervisor_contrato', 1)$q$],
      ['UQ correspondencia: misma llave, otra tabla_origen (cubre tabla_origen)', 'ACEPTADO',
       $q$INSERT INTO migracion_correspondencia (migracion_lote_id, tabla_origen, llave_origen, tabla_destino, id_destino) VALUES ((SELECT min(id) FROM migracion_lote), 'argo.acta_inicio', '123|2023', 'contrato_general', 1)$q$],
      ['UQ homologacion: duplicado exacto (tabla_origen, valor_origen, columna_destino)', 'RECHAZADO',
       $q$INSERT INTO migracion_homologacion (tabla_origen, valor_origen, columna_destino) VALUES ('argo.contrato_general.unidad_ejecutora', '1', 'contrato_general.unidad_ejecutora_id')$q$],
      ['UQ homologacion: mismo valor, otra columna_destino (cubre columna_destino)', 'ACEPTADO',
       $q$INSERT INTO migracion_homologacion (tabla_origen, valor_origen, columna_destino) VALUES ('argo.contrato_general.unidad_ejecutora', '1', 'contrato_general.tipo_contrato_id')$q$],
      ['UQ homologacion: mismo valor, otra tabla_origen (cubre tabla_origen)', 'ACEPTADO',
       $q$INSERT INTO migracion_homologacion (tabla_origen, valor_origen, columna_destino) VALUES ('argo.parametros', '1', 'contrato_general.unidad_ejecutora_id')$q$],
      ['UQ registro_legado: duplicado exacto (tabla_origen, llave_origen, motivo)', 'RECHAZADO',
       $q$INSERT INTO migracion_registro_legado (migracion_lote_id, tabla_origen, llave_origen, motivo, datos_origen) VALUES ((SELECT min(id) FROM migracion_lote), 'argo.lugar_ejecucion', '77', 'SIN_CORRESPONDENCIA', '{}')$q$],
      ['UQ registro_legado: misma llave, otro motivo (cubre motivo)', 'ACEPTADO',
       $q$INSERT INTO migracion_registro_legado (migracion_lote_id, tabla_origen, llave_origen, motivo, datos_origen) VALUES ((SELECT min(id) FROM migracion_lote), 'argo.lugar_ejecucion', '77', 'HUERFANO', '{}')$q$],
      ['UQ registro_legado: misma llave, otra tabla_origen (cubre tabla_origen)', 'ACEPTADO',
       $q$INSERT INTO migracion_registro_legado (migracion_lote_id, tabla_origen, llave_origen, motivo, datos_origen) VALUES ((SELECT min(id) FROM migracion_lote), 'argo.ordenadores', '77', 'SIN_CORRESPONDENCIA', '{}')$q$],
      ['ck_motivo_migracion_registro_legado', 'RECHAZADO',
       $q$INSERT INTO migracion_registro_legado (migracion_lote_id, tabla_origen, llave_origen, motivo, datos_origen) VALUES ((SELECT min(id) FROM migracion_lote), 'argo.x', '1', 'OTRO', '{}')$q$],
      ['ck_tabla_destino_migracion_correspondencia', 'RECHAZADO',
       $q$INSERT INTO migracion_correspondencia (migracion_lote_id, tabla_origen, llave_origen, tabla_destino, id_destino) VALUES ((SELECT min(id) FROM migracion_lote), 'argo.x', '1', 'tabla_inexistente', 1)$q$],
      ['fk_migracion_correspondencia_contrato_general', 'RECHAZADO',
       $q$INSERT INTO migracion_correspondencia (migracion_lote_id, tabla_origen, llave_origen, tabla_destino, id_destino, contrato_general_id) VALUES ((SELECT min(id) FROM migracion_lote), 'argo.acta_inicio', '5', 'acta_inicio', 5, -1)$q$],
      ['fk_migracion_registro_legado_contrato_general', 'RECHAZADO',
       $q$INSERT INTO migracion_registro_legado (migracion_lote_id, tabla_origen, llave_origen, contrato_general_id, motivo, datos_origen) VALUES ((SELECT min(id) FROM migracion_lote), 'argo.x', '9', -1, 'HUERFANO', '{}')$q$],
      ['fk_migracion_registro_legado_migracion_lote', 'RECHAZADO',
       $q$INSERT INTO migracion_registro_legado (migracion_lote_id, tabla_origen, llave_origen, motivo, datos_origen) VALUES (-1, 'argo.x', '1', 'HUERFANO', '{}')$q$],
      ['ck_estado_migracion_lote', 'RECHAZADO',
       $q$INSERT INTO migracion_lote (nombre, fuente, usuario, estado) VALUES ('x', 'x', 'x', 'PAUSADO')$q$],
      ['ck_fecha_fin_migracion_lote', 'RECHAZADO',
       $q$INSERT INTO migracion_lote (nombre, fuente, usuario, fecha_inicio, fecha_fin) VALUES ('y', 'y', 'y', now(), now() - interval '1 day')$q$],
      ['datos_origen NOT NULL', 'RECHAZADO',
       $q$INSERT INTO migracion_registro_legado (migracion_lote_id, tabla_origen, llave_origen, motivo, datos_origen) VALUES ((SELECT min(id) FROM migracion_lote), 'argo.x', '2', 'HUERFANO', NULL)$q$]
    ];
    i int;
BEGIN
    FOR i IN 1 .. array_length(casos, 1) LOOP
        BEGIN
            EXECUTE casos[i][3];
            INSERT INTO resultado VALUES (i, casos[i][1], casos[i][2], 'ACEPTADO');
        EXCEPTION WHEN OTHERS THEN
            INSERT INTO resultado VALUES (i, casos[i][1], casos[i][2], 'RECHAZADO: ' || SQLERRM);
        END;
    END LOOP;
END $$;
\echo '--- Casos (esperado frente a obtenido)'
SELECT n AS "#", caso AS "Caso", esperado AS "Esperado", obtenido AS "Obtenido",
       CASE WHEN obtenido LIKE esperado || '%' THEN 'OK' ELSE 'FALLA' END AS "Resultado"
FROM resultado ORDER BY n;
SELECT count(*) FILTER (WHERE obtenido LIKE esperado || '%') || ' de ' || count(*) || ' casos como se esperaba' AS "Resumen" FROM resultado;

\echo '--- Trazabilidad: todo lo migrado y conservado del contrato 123 de 2023'
SELECT 'migracion_correspondencia' AS fuente, tabla_origen, llave_origen, tabla_destino || ' id ' || id_destino AS detalle
FROM migracion_correspondencia WHERE contrato_general_id = :contrato_id
UNION ALL
SELECT 'migracion_registro_legado', tabla_origen, llave_origen, motivo || ' ' || (datos_origen ->> 'direccion')
FROM migracion_registro_legado WHERE contrato_general_id = :contrato_id;
