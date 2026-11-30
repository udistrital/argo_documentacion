-- Pruebas de las restricciones del esquema migracion con datos ficticios (solo en el contenedor local).
-- Cada caso inválido corre en un bloque que captura el error esperado; no hay DELETE.
\set ON_ERROR_STOP 1
SET search_path TO migracion;

INSERT INTO gestion_contractual.contrato_general (vigencia_id, unidad_ejecutora_id, consecutivo_elaboracion)
VALUES (2019, 6818, 'PRUEBA-421') RETURNING id AS contrato_id \gset

INSERT INTO lote_migracion (nombre, fuente, usuario) VALUES ('ensayo-local', 'datos ficticios', current_user)
RETURNING id AS lote_id \gset

INSERT INTO correspondencia (lote_migracion_id, tabla_origen, llave_origen, tabla_destino, id_destino, contrato_general_id)
VALUES (:lote_id, 'argo.contrato_general', '1234|2019', 'contrato_general', :contrato_id, :contrato_id);

INSERT INTO homologacion (tabla_origen, valor_origen, descripcion_origen, columna_destino, tipo_parametro_id, valor_destino)
VALUES ('argo.contrato_general.unidad_ejecutora', '1', 'Rectoría', 'contrato_general.unidad_ejecutora_id', 146, 6818);

INSERT INTO registro_legado (lote_migracion_id, tabla_origen, llave_origen, contrato_general_id, motivo, datos_origen)
VALUES (:lote_id, 'argo.lugar_ejecucion', '77', :contrato_id, 'SIN_CORRESPONDENCIA',
        '{"id": 77, "direccion": "Cra 7 # 40-53", "sede": "CENTRAL", "dependencia": "OATI", "ciudad": 96}');

\echo '--- Filas válidas'
SELECT 'lote_migracion' AS tabla, count(*) FROM lote_migracion
UNION ALL SELECT 'correspondencia', count(*) FROM correspondencia
UNION ALL SELECT 'homologacion', count(*) FROM homologacion
UNION ALL SELECT 'registro_legado', count(*) FROM registro_legado;

\echo '--- Casos inválidos (cada uno debe ser RECHAZADO)'
CREATE TEMP TABLE resultado (caso text, resultado text);
DO $$
DECLARE
    casos text[][] := ARRAY[
      ['ck_motivo_registro_legado',
       $q$INSERT INTO registro_legado (lote_migracion_id, tabla_origen, llave_origen, motivo, datos_origen) VALUES ((SELECT min(id) FROM lote_migracion), 'argo.x', '1', 'OTRO', '{}')$q$],
      ['ck_tabla_destino_correspondencia',
       $q$INSERT INTO correspondencia (lote_migracion_id, tabla_origen, llave_origen, tabla_destino, id_destino) VALUES ((SELECT min(id) FROM lote_migracion), 'argo.x', '1', 'tabla_inexistente', 1)$q$],
      ['uq_tabla_origen_llave_origen_tabla_destino_correspondencia',
       $q$INSERT INTO correspondencia (lote_migracion_id, tabla_origen, llave_origen, tabla_destino, id_destino) VALUES ((SELECT min(id) FROM lote_migracion), 'argo.contrato_general', '1234|2019', 'contrato_general', 99)$q$],
      ['uq_tabla_origen_valor_origen_columna_destino_homologacion',
       $q$INSERT INTO homologacion (tabla_origen, valor_origen, columna_destino) VALUES ('argo.contrato_general.unidad_ejecutora', '1', 'contrato_general.unidad_ejecutora_id')$q$],
      ['fk_correspondencia_contrato_general',
       $q$INSERT INTO correspondencia (lote_migracion_id, tabla_origen, llave_origen, tabla_destino, id_destino, contrato_general_id) VALUES ((SELECT min(id) FROM lote_migracion), 'argo.acta_inicio', '5', 'acta_inicio', 5, -1)$q$],
      ['fk_registro_legado_lote_migracion',
       $q$INSERT INTO registro_legado (lote_migracion_id, tabla_origen, llave_origen, motivo, datos_origen) VALUES (-1, 'argo.x', '1', 'HUERFANO', '{}')$q$],
      ['ck_estado_lote_migracion',
       $q$INSERT INTO lote_migracion (nombre, fuente, usuario, estado) VALUES ('x', 'x', 'x', 'PAUSADO')$q$],
      ['ck_fecha_fin_lote_migracion',
       $q$INSERT INTO lote_migracion (nombre, fuente, usuario, fecha_inicio, fecha_fin) VALUES ('y', 'y', 'y', now(), now() - interval '1 day')$q$],
      ['datos_origen NOT NULL',
       $q$INSERT INTO registro_legado (lote_migracion_id, tabla_origen, llave_origen, motivo, datos_origen) VALUES ((SELECT min(id) FROM lote_migracion), 'argo.x', '2', 'HUERFANO', NULL)$q$]
    ];
    i int;
BEGIN
    FOR i IN 1 .. array_length(casos, 1) LOOP
        BEGIN
            EXECUTE casos[i][2];
            INSERT INTO resultado VALUES (casos[i][1], 'ACEPTADO (error)');
        EXCEPTION WHEN OTHERS THEN
            INSERT INTO resultado VALUES (casos[i][1], 'RECHAZADO: ' || SQLERRM);
        END;
    END LOOP;
END $$;
SELECT caso AS "Restricción", resultado AS "Resultado" FROM resultado;

\echo '--- Consulta de trazabilidad: todo lo migrado y conservado de un contrato'
SELECT 'correspondencia' AS fuente, tabla_origen, llave_origen, tabla_destino || '#' || id_destino AS detalle
FROM correspondencia WHERE contrato_general_id = :contrato_id
UNION ALL
SELECT 'registro_legado', tabla_origen, llave_origen, motivo || ' ' || (datos_origen ->> 'direccion')
FROM registro_legado WHERE contrato_general_id = :contrato_id;
