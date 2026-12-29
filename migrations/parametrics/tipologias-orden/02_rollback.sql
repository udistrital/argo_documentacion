SET client_encoding TO 'UTF8';
-- Reversión por borrado lógico (activo = FALSE) de las tipologías de Orden con la marca. Ver README.md antes de ejecutarlo.
BEGIN;

CREATE TEMP TABLE copias ON COMMIT DROP AS
SELECT h.id, h.activo
FROM parametros.parametro h
JOIN parametros.tipo_parametro tt ON tt.id = h.tipo_parametro_id AND tt.codigo_abreviacion = 'TE'
JOIN parametros.area_tipo a ON a.id = tt.area_tipo_id AND a.codigo_abreviacion = 'GC_ARGO'
JOIN parametros.parametro k ON k.id = h.parametro_padre_id AND k.codigo_abreviacion IN ('ORS', 'OCOM')
JOIN parametros.tipo_parametro tk ON tk.id = k.tipo_parametro_id AND tk.codigo_abreviacion = 'CON' AND tk.area_tipo_id = a.id
JOIN parametros.parametro o ON o.id = k.parametro_padre_id AND o.codigo_abreviacion = 'ORD'
WHERE strpos(COALESCE(h.descripcion, ''), '[Semilla: issue #450]') > 0;

DO $$
BEGIN
    IF (SELECT COUNT(*) FROM parametros.area_tipo WHERE codigo_abreviacion = 'GC_ARGO') <> 1 THEN
        RAISE EXCEPTION 'Rollback cancelado: se esperaba exactamente un área con código GC_ARGO.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM copias WHERE activo) THEN
        RAISE NOTICE 'No hay tipologías de Orden activas con la marca. No hay nada que revertir.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM parametros.parametro hijo
        WHERE hijo.activo AND hijo.parametro_padre_id IN (SELECT id FROM copias WHERE activo)
    ) OR EXISTS (
        SELECT 1 FROM parametros.parametro_periodo pp
        WHERE pp.activo AND pp.parametro_id IN (SELECT id FROM copias WHERE activo)
    ) THEN
        RAISE EXCEPTION 'Rollback cancelado: hay parámetros o periodos activos que dependen de estas tipologías.';
    END IF;
END $$;

UPDATE parametros.parametro p
SET activo = FALSE,
    fecha_modificacion = CURRENT_TIMESTAMP
WHERE p.id IN (SELECT id FROM copias WHERE activo);

COMMIT;
