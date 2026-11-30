-- =====================================================================
-- ARGO · Migración ARGO v1 → modelo v2 de gestión contractual (#421)
-- DDL PROPUESTO de las tablas adicionales. NO se ejecuta en ningún
-- ambiente: es insumo para la validación del analista, el LT y el DBA.
-- Se validó solo en un contenedor local postgres:14 (ver ../evidencias).
--
-- Modelo destino: udistrital/gestion_contractual_crud, develop 4bb8dd1 (sin cambios en el archivo desde 7a988cf),
-- database/gestion_contractual.sql (esquema gestion_contractual).
-- Fuente del diseño: ../modelo-migracion.dbml (debe quedar idéntico).
--
-- Esquema: migracion (propuesto; pregunta abierta para el LT y el DBA).
-- Las FK hacia gestion_contractual están en un bloque aparte, al final,
-- que solo se aplica si ambos esquemas están en la misma BD.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS migracion;
SET search_path TO migracion;

CREATE TABLE lote_migracion (
    id SERIAL NOT NULL,
    nombre VARCHAR(100) NOT NULL,
    descripcion VARCHAR(500),
    fuente VARCHAR(250) NOT NULL,
    estado VARCHAR(20) DEFAULT 'EN_CURSO' NOT NULL,
    fecha_inicio TIMESTAMP DEFAULT NOW() NOT NULL,
    fecha_fin TIMESTAMP,
    usuario VARCHAR(63) NOT NULL,
    activo BOOLEAN DEFAULT TRUE NOT NULL,
    fecha_creacion TIMESTAMP DEFAULT NOW() NOT NULL,
    fecha_modificacion TIMESTAMP DEFAULT NOW() NOT NULL,
    CONSTRAINT pk_lote_migracion PRIMARY KEY (id),
    CONSTRAINT uq_nombre_lote_migracion UNIQUE (nombre),
    CONSTRAINT ck_estado_lote_migracion CHECK (estado IN ('EN_CURSO', 'FINALIZADO', 'FALLIDO', 'REVERTIDO')),
    CONSTRAINT ck_fecha_fin_lote_migracion CHECK (fecha_fin IS NULL OR fecha_fin >= fecha_inicio)
);

CREATE TABLE correspondencia (
    id SERIAL NOT NULL,
    lote_migracion_id INTEGER NOT NULL,
    tabla_origen VARCHAR(127) NOT NULL,
    llave_origen VARCHAR(100) NOT NULL,
    tabla_destino VARCHAR(63) NOT NULL,
    id_destino INTEGER NOT NULL,
    contrato_general_id INTEGER,
    observacion VARCHAR(500),
    activo BOOLEAN DEFAULT TRUE NOT NULL,
    fecha_creacion TIMESTAMP DEFAULT NOW() NOT NULL,
    fecha_modificacion TIMESTAMP DEFAULT NOW() NOT NULL,
    CONSTRAINT pk_correspondencia PRIMARY KEY (id),
    CONSTRAINT uq_tabla_origen_llave_origen_tabla_destino_correspondencia UNIQUE (tabla_origen, llave_origen, tabla_destino),
    CONSTRAINT ck_tabla_destino_correspondencia CHECK (tabla_destino IN (
        'contrato_general', 'estado_contrato', 'supervisor_contrato', 'ordenador_contrato',
        'contrato_arrendamiento', 'convenio', 'especificacion_tecnica', 'disponibilidad_presupuestal',
        'registro_presupuestal', 'poliza', 'estado_poliza', 'amparo_poliza', 'documento_contrato', 'acta_inicio')),
    CONSTRAINT fk_correspondencia_lote_migracion FOREIGN KEY (lote_migracion_id) REFERENCES lote_migracion(id)
);
CREATE INDEX idx_correspondencia_lote_migracion_id ON correspondencia(lote_migracion_id);
CREATE INDEX idx_correspondencia_tabla_destino_id_destino ON correspondencia(tabla_destino, id_destino);
CREATE INDEX idx_correspondencia_contrato_general_id ON correspondencia(contrato_general_id);

CREATE TABLE homologacion (
    id SERIAL NOT NULL,
    tabla_origen VARCHAR(127) NOT NULL,
    valor_origen VARCHAR(100) NOT NULL,
    descripcion_origen VARCHAR(250),
    columna_destino VARCHAR(127) NOT NULL,
    tipo_parametro_id INTEGER,
    valor_destino INTEGER,
    observacion VARCHAR(500),
    activo BOOLEAN DEFAULT TRUE NOT NULL,
    fecha_creacion TIMESTAMP DEFAULT NOW() NOT NULL,
    fecha_modificacion TIMESTAMP DEFAULT NOW() NOT NULL,
    CONSTRAINT pk_homologacion PRIMARY KEY (id),
    CONSTRAINT uq_tabla_origen_valor_origen_columna_destino_homologacion UNIQUE (tabla_origen, valor_origen, columna_destino)
);
CREATE INDEX idx_homologacion_columna_destino ON homologacion(columna_destino);

CREATE TABLE registro_legado (
    id SERIAL NOT NULL,
    lote_migracion_id INTEGER NOT NULL,
    tabla_origen VARCHAR(127) NOT NULL,
    llave_origen VARCHAR(100) NOT NULL,
    contrato_general_id INTEGER,
    motivo VARCHAR(30) NOT NULL,
    columnas VARCHAR(500),
    datos_origen JSONB NOT NULL,
    activo BOOLEAN DEFAULT TRUE NOT NULL,
    fecha_creacion TIMESTAMP DEFAULT NOW() NOT NULL,
    fecha_modificacion TIMESTAMP DEFAULT NOW() NOT NULL,
    CONSTRAINT pk_registro_legado PRIMARY KEY (id),
    CONSTRAINT uq_tabla_origen_llave_origen_motivo_registro_legado UNIQUE (tabla_origen, llave_origen, motivo),
    CONSTRAINT ck_motivo_registro_legado CHECK (motivo IN (
        'SIN_CORRESPONDENCIA', 'REGISTRO_ADICIONAL', 'PERDIDA_PRECISION', 'EXCEDE_LONGITUD',
        'HUERFANO', 'DUPLICADO', 'CATALOGO_LEGADO')),
    CONSTRAINT fk_registro_legado_lote_migracion FOREIGN KEY (lote_migracion_id) REFERENCES lote_migracion(id)
);
CREATE INDEX idx_registro_legado_lote_migracion_id ON registro_legado(lote_migracion_id);
CREATE INDEX idx_registro_legado_tabla_origen_llave_origen ON registro_legado(tabla_origen, llave_origen);
CREATE INDEX idx_registro_legado_contrato_general_id ON registro_legado(contrato_general_id);

-- ---------------------------------------------------------------------
-- Comentarios
-- ---------------------------------------------------------------------
COMMENT ON TABLE lote_migracion IS 'Cada ejecución de la migración de ARGO v1 al modelo v2 (ensayo o definitiva). Permite saber qué ejecución creó cada correspondencia y cada registro legado';
COMMENT ON COLUMN lote_migracion.id IS 'Identificador del lote';
COMMENT ON COLUMN lote_migracion.nombre IS 'Nombre único del lote, por ejemplo ensayo-01 o produccion';
COMMENT ON COLUMN lote_migracion.descripcion IS 'Descripción libre del lote';
COMMENT ON COLUMN lote_migracion.fuente IS 'Origen de los datos, por ejemplo ARGO v1 producción, pg_dump de una fecha';
COMMENT ON COLUMN lote_migracion.estado IS 'Estado de la ejecución: EN_CURSO, FINALIZADO, FALLIDO o REVERTIDO';
COMMENT ON COLUMN lote_migracion.fecha_inicio IS 'Inicio de la ejecución';
COMMENT ON COLUMN lote_migracion.fecha_fin IS 'Fin de la ejecución; nulo mientras está en curso';
COMMENT ON COLUMN lote_migracion.usuario IS 'Usuario de base de datos que ejecutó la carga';
COMMENT ON COLUMN lote_migracion.activo IS 'Borrado lógico';
COMMENT ON COLUMN lote_migracion.fecha_creacion IS 'Fecha de creación del registro';
COMMENT ON COLUMN lote_migracion.fecha_modificacion IS 'Fecha de la última modificación del registro';

COMMENT ON TABLE correspondencia IS 'Trazabilidad entre la llave de cada fila migrada de ARGO v1 y el id que recibió en el modelo v2';
COMMENT ON COLUMN correspondencia.id IS 'Identificador de la correspondencia';
COMMENT ON COLUMN correspondencia.lote_migracion_id IS 'Lote que creó la correspondencia';
COMMENT ON COLUMN correspondencia.tabla_origen IS 'Tabla de ARGO v1 calificada con su esquema, por ejemplo argo.contrato_general';
COMMENT ON COLUMN correspondencia.llave_origen IS 'Llave primaria de la fila en ARGO v1 como texto; las compuestas se separan con | (numero_contrato|vigencia)';
COMMENT ON COLUMN correspondencia.tabla_destino IS 'Tabla del esquema gestion_contractual donde quedó la fila';
COMMENT ON COLUMN correspondencia.id_destino IS 'id de la fila en tabla_destino. Sin FK física porque apunta a varias tablas';
COMMENT ON COLUMN correspondencia.contrato_general_id IS 'Contrato v2 al que pertenece la fila migrada, para consultar todo lo migrado de un contrato';
COMMENT ON COLUMN correspondencia.observacion IS 'Observación de la carga, por ejemplo la regla de transformación aplicada';
COMMENT ON COLUMN correspondencia.activo IS 'Borrado lógico';
COMMENT ON COLUMN correspondencia.fecha_creacion IS 'Fecha de creación del registro';
COMMENT ON COLUMN correspondencia.fecha_modificacion IS 'Fecha de la última modificación del registro';

COMMENT ON TABLE homologacion IS 'Equivalencia entre un valor de ARGO v1 y el id que le corresponde en el modelo v2 (Parámetros CRUD u OIKOS)';
COMMENT ON COLUMN homologacion.id IS 'Identificador de la homologación';
COMMENT ON COLUMN homologacion.tabla_origen IS 'Tabla o columna de ARGO v1 de donde sale el valor, por ejemplo argo.parametros o argo.contrato_general.sede_solicitante';
COMMENT ON COLUMN homologacion.valor_origen IS 'Valor o id en ARGO v1, como texto';
COMMENT ON COLUMN homologacion.descripcion_origen IS 'Descripción del valor en ARGO v1, para revisión del analista';
COMMENT ON COLUMN homologacion.columna_destino IS 'Columna del modelo v2 que recibe el valor, por ejemplo contrato_general.tipo_compromiso_id';
COMMENT ON COLUMN homologacion.tipo_parametro_id IS 'Parámetros CRUD, tipo de parámetro de la columna destino; nulo si el destino no es Parámetros CRUD';
COMMENT ON COLUMN homologacion.valor_destino IS 'id en el sistema destino (Parámetros CRUD u OIKOS, según columna_destino). Nulo = sin homologar: la carga se detiene';
COMMENT ON COLUMN homologacion.observacion IS 'Observación del analista sobre la equivalencia';
COMMENT ON COLUMN homologacion.activo IS 'Borrado lógico';
COMMENT ON COLUMN homologacion.fecha_creacion IS 'Fecha de creación del registro';
COMMENT ON COLUMN homologacion.fecha_modificacion IS 'Fecha de la última modificación del registro';

COMMENT ON TABLE registro_legado IS 'Datos de ARGO v1 sin correspondencia en el modelo v2: la fila completa en JSON y el motivo. Contiene datos personales: retención y acceso por validar con el DBA';
COMMENT ON COLUMN registro_legado.id IS 'Identificador del registro legado';
COMMENT ON COLUMN registro_legado.lote_migracion_id IS 'Lote que guardó el registro';
COMMENT ON COLUMN registro_legado.tabla_origen IS 'Tabla de ARGO v1 calificada con su esquema';
COMMENT ON COLUMN registro_legado.llave_origen IS 'Llave primaria de la fila en ARGO v1 como texto (mismo formato que correspondencia.llave_origen)';
COMMENT ON COLUMN registro_legado.contrato_general_id IS 'Contrato v2 relacionado; nulo para catálogos y huérfanos';
COMMENT ON COLUMN registro_legado.motivo IS 'Por qué no pasó completo: SIN_CORRESPONDENCIA, REGISTRO_ADICIONAL, PERDIDA_PRECISION, EXCEDE_LONGITUD, HUERFANO, DUPLICADO o CATALOGO_LEGADO';
COMMENT ON COLUMN registro_legado.columnas IS 'Columnas afectadas, separadas por coma; nulo = fila completa';
COMMENT ON COLUMN registro_legado.datos_origen IS 'Fila completa de ARGO v1 (row_to_json), sin transformar';
COMMENT ON COLUMN registro_legado.activo IS 'Borrado lógico';
COMMENT ON COLUMN registro_legado.fecha_creacion IS 'Fecha de creación del registro';
COMMENT ON COLUMN registro_legado.fecha_modificacion IS 'Fecha de la última modificación del registro';

-- =====================================================================
-- BLOQUE CONDICIONADO: solo si ambos esquemas están en la misma BD.
-- FK de migracion hacia gestion_contractual.contrato_general. Si el
-- esquema gestion_contractual no existe en esta BD, el bloque no crea
-- nada y solo deja un NOTICE.
-- =====================================================================
DO $$
BEGIN
    IF to_regclass('gestion_contractual.contrato_general') IS NOT NULL THEN
        ALTER TABLE migracion.correspondencia
            ADD CONSTRAINT fk_correspondencia_contrato_general
            FOREIGN KEY (contrato_general_id) REFERENCES gestion_contractual.contrato_general(id);
        ALTER TABLE migracion.registro_legado
            ADD CONSTRAINT fk_registro_legado_contrato_general
            FOREIGN KEY (contrato_general_id) REFERENCES gestion_contractual.contrato_general(id);
    ELSE
        RAISE NOTICE 'gestion_contractual.contrato_general no está en esta BD: no se crean las FK hacia el modelo v2';
    END IF;
END
$$;
