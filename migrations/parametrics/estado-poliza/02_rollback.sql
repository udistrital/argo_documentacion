SET client_encoding TO 'UTF8';
-- Reversión de los estados de la póliza (EST_POLIZA). Ver README.md antes de ejecutarlo.
BEGIN;

DO $$
DECLARE
    v_tipo_id parametros.tipo_parametro.id%TYPE;
    v_tipo_count INTEGER;
    v_param_count INTEGER;
    v_param_id parametros.parametro.id%TYPE;
    v_param_semilla BOOLEAN;
    v RECORD;
BEGIN
    IF (SELECT COUNT(*) FROM parametros.area_tipo a WHERE a.codigo_abreviacion = 'GC_ARGO') <> 1 THEN
        RAISE EXCEPTION 'Rollback cancelado: se esperaba exactamente un área con código GC_ARGO.';
    END IF;

    SELECT COUNT(*)
    INTO v_tipo_count
    FROM parametros.tipo_parametro t
    JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
    WHERE a.codigo_abreviacion = 'GC_ARGO'
      AND (t.codigo_abreviacion = 'EST_POLIZA' OR t.nombre = 'Estados de la póliza');

    IF v_tipo_count > 1 THEN
        RAISE EXCEPTION 'Rollback cancelado: hay tipos duplicados o con identidad incompatible.';
    END IF;

    IF v_tipo_count = 0 THEN
        RAISE NOTICE 'El tipo EST_POLIZA no existe. No hay registros que revertir.';
        RETURN;
    END IF;

    SELECT t.id
    INTO v_tipo_id
    FROM parametros.tipo_parametro t
    JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
    WHERE a.codigo_abreviacion = 'GC_ARGO'
      AND t.codigo_abreviacion = 'EST_POLIZA'
      AND t.nombre = 'Estados de la póliza';

    IF v_tipo_id IS NULL THEN
        RAISE EXCEPTION 'Rollback cancelado: el tipo encontrado no coincide con la identidad esperada.';
    END IF;

    FOR v IN
        SELECT *
        FROM (VALUES
            ('POR_REGISTRAR_ACTA', 'Por registrar acta'),
            ('ACTA_REGISTRADA', 'Acta registrada'),
            ('EN_REVISION_JEFE', 'En revisión del jefe'),
            ('ACTA_APROBADA_JEFE', 'Aprobada por el jefe'),
            ('EN_REVISION_SUPERV', 'En revisión del supervisor'),
            ('ACTA_APROBADA_SUPERV', 'Aprobada por el supervisor'),
            ('RECHAZADA', 'Rechazada')
        ) AS esperados(codigo, nombre)
    LOOP
        SELECT COUNT(*)
        INTO v_param_count
        FROM parametros.parametro p
        WHERE p.tipo_parametro_id = v_tipo_id
          AND (p.codigo_abreviacion = v.codigo OR p.nombre = v.nombre);

        IF v_param_count > 1 THEN
            RAISE EXCEPTION 'Rollback cancelado: hay duplicados para código % o nombre %.', v.codigo, v.nombre;
        END IF;

        IF v_param_count = 1 THEN
            v_param_id := NULL;
            SELECT p.id, strpos(COALESCE(p.descripcion, ''), '[Semilla: issue #447]') > 0
            INTO v_param_id, v_param_semilla
            FROM parametros.parametro p
            WHERE p.tipo_parametro_id = v_tipo_id
              AND p.codigo_abreviacion = v.codigo
              AND p.nombre = v.nombre;

            IF v_param_id IS NULL THEN
                RAISE EXCEPTION 'Rollback cancelado: identidad incompatible para código % y nombre %.', v.codigo, v.nombre;
            END IF;

            IF v_param_semilla AND (
                EXISTS (SELECT 1 FROM parametros.parametro_periodo pp WHERE pp.parametro_id = v_param_id)
                OR EXISTS (SELECT 1 FROM parametros.parametro hijo WHERE hijo.parametro_padre_id = v_param_id)
            ) THEN
                RAISE EXCEPTION 'Rollback cancelado: el parámetro % tiene dependencias.', v.codigo;
            END IF;
        END IF;
    END LOOP;
END $$;

DELETE FROM parametros.parametro p
WHERE p.tipo_parametro_id = (
    SELECT t.id
    FROM parametros.tipo_parametro t
    JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
    WHERE a.codigo_abreviacion = 'GC_ARGO'
      AND t.nombre = 'Estados de la póliza'
      AND t.codigo_abreviacion = 'EST_POLIZA'
)
AND strpos(COALESCE(p.descripcion, ''), '[Semilla: issue #447]') > 0
AND (p.codigo_abreviacion, p.nombre) IN (
    ('POR_REGISTRAR_ACTA', 'Por registrar acta'),
    ('ACTA_REGISTRADA', 'Acta registrada'),
    ('EN_REVISION_JEFE', 'En revisión del jefe'),
    ('ACTA_APROBADA_JEFE', 'Aprobada por el jefe'),
    ('EN_REVISION_SUPERV', 'En revisión del supervisor'),
    ('ACTA_APROBADA_SUPERV', 'Aprobada por el supervisor'),
    ('RECHAZADA', 'Rechazada')
);

DELETE FROM parametros.tipo_parametro t
USING parametros.area_tipo a
WHERE t.area_tipo_id = a.id
  AND a.codigo_abreviacion = 'GC_ARGO'
  AND t.nombre = 'Estados de la póliza'
  AND t.codigo_abreviacion = 'EST_POLIZA'
  AND strpos(COALESCE(t.descripcion, ''), '[Semilla: issue #447]') > 0
  AND NOT EXISTS (SELECT 1 FROM parametros.parametro p WHERE p.tipo_parametro_id = t.id);

COMMIT;
