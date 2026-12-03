-- =====================================================================
-- ARGO · Migración ARGO v1 → modelo v2 de gestión contractual (#421)
-- DDL PROPUESTO de las tablas de apoyo a la migración. NO se ejecuta en
-- ningún ambiente: es insumo para la validación del analista, el LT y el
-- DBA. Se validó solo en un contenedor local postgres:14 (../evidencias).
--
-- Van en el mismo esquema del modelo (gestion_contractual), con el prefijo
-- migracion_ para distinguirlas de las tablas de negocio. Guardan solo los
-- registros de ARGO v1 que no caben en el modelo v2 y su relación con el
-- contrato v2.
--
-- Modelo destino: udistrital/gestion_contractual_crud, develop 4bb8dd1
-- (database/gestion_contractual.sql sin cambios desde 7a988cf).
-- Fuente del diseño: ../modelo-migracion.dbml (debe quedar idéntico).
--
-- Se ejecuta DESPUÉS de gestion_contractual.sql y en una sola transacción:
--   psql -v ON_ERROR_STOP=1 --single-transaction -f tablas-adicionales.sql
-- =====================================================================

SET search_path TO gestion_contractual;

DO $$
BEGIN
    IF to_regclass('gestion_contractual.contrato_general') IS NULL THEN
        RAISE EXCEPTION 'Falta el modelo v2: ejecute primero gestion_contractual.sql';
    END IF;
END
$$;

CREATE TABLE migracion_lote (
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
    CONSTRAINT pk_migracion_lote PRIMARY KEY (id),
    CONSTRAINT uq_nombre_migracion_lote UNIQUE (nombre),
    CONSTRAINT ck_estado_migracion_lote CHECK (estado IN ('EN_CURSO', 'FINALIZADO', 'FALLIDO', 'REVERTIDO')),
    CONSTRAINT ck_fecha_fin_migracion_lote CHECK (fecha_fin IS NULL OR fecha_fin >= fecha_inicio)
);

CREATE TABLE migracion_correspondencia (
    id SERIAL NOT NULL,
    migracion_lote_id INTEGER NOT NULL,
    tabla_origen VARCHAR(127) NOT NULL,
    llave_origen VARCHAR(100) NOT NULL,
    tabla_destino VARCHAR(63) NOT NULL,
    id_destino INTEGER NOT NULL,
    contrato_general_id INTEGER,
    observacion VARCHAR(500),
    activo BOOLEAN DEFAULT TRUE NOT NULL,
    fecha_creacion TIMESTAMP DEFAULT NOW() NOT NULL,
    fecha_modificacion TIMESTAMP DEFAULT NOW() NOT NULL,
    CONSTRAINT pk_migracion_correspondencia PRIMARY KEY (id),
    CONSTRAINT uq_llave_origen_migracion_correspondencia UNIQUE (tabla_origen, llave_origen, tabla_destino),
    CONSTRAINT ck_tabla_destino_migracion_correspondencia CHECK (tabla_destino IN (
        'contrato_general', 'estado_contrato', 'supervisor_contrato', 'ordenador_contrato',
        'contrato_arrendamiento', 'convenio', 'especificacion_tecnica', 'disponibilidad_presupuestal',
        'registro_presupuestal', 'poliza', 'estado_poliza', 'amparo_poliza', 'documento_contrato', 'acta_inicio')),
    CONSTRAINT fk_migracion_correspondencia_migracion_lote FOREIGN KEY (migracion_lote_id) REFERENCES migracion_lote(id),
    CONSTRAINT fk_migracion_correspondencia_contrato_general FOREIGN KEY (contrato_general_id) REFERENCES contrato_general(id)
);
CREATE INDEX idx_migracion_correspondencia_migracion_lote_id ON migracion_correspondencia(migracion_lote_id);
CREATE INDEX idx_migracion_correspondencia_tabla_destino_id_destino ON migracion_correspondencia(tabla_destino, id_destino);
CREATE INDEX idx_migracion_correspondencia_contrato_general_id ON migracion_correspondencia(contrato_general_id);

CREATE TABLE migracion_homologacion (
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
    CONSTRAINT pk_migracion_homologacion PRIMARY KEY (id),
    CONSTRAINT uq_valor_origen_migracion_homologacion UNIQUE (tabla_origen, valor_origen, columna_destino)
);
CREATE INDEX idx_migracion_homologacion_columna_destino ON migracion_homologacion(columna_destino);

CREATE TABLE migracion_registro_legado (
    id SERIAL NOT NULL,
    migracion_lote_id INTEGER NOT NULL,
    tabla_origen VARCHAR(127) NOT NULL,
    llave_origen VARCHAR(100) NOT NULL,
    contrato_general_id INTEGER,
    motivo VARCHAR(30) NOT NULL,
    columnas VARCHAR(500),
    datos_origen JSONB NOT NULL,
    activo BOOLEAN DEFAULT TRUE NOT NULL,
    fecha_creacion TIMESTAMP DEFAULT NOW() NOT NULL,
    fecha_modificacion TIMESTAMP DEFAULT NOW() NOT NULL,
    CONSTRAINT pk_migracion_registro_legado PRIMARY KEY (id),
    CONSTRAINT uq_llave_origen_migracion_registro_legado UNIQUE (tabla_origen, llave_origen, motivo),
    CONSTRAINT ck_motivo_migracion_registro_legado CHECK (motivo IN (
        'SIN_CORRESPONDENCIA', 'REGISTRO_ADICIONAL', 'PERDIDA_PRECISION', 'EXCEDE_LONGITUD',
        'HUERFANO', 'DUPLICADO', 'CATALOGO_LEGADO')),
    CONSTRAINT fk_migracion_registro_legado_migracion_lote FOREIGN KEY (migracion_lote_id) REFERENCES migracion_lote(id),
    CONSTRAINT fk_migracion_registro_legado_contrato_general FOREIGN KEY (contrato_general_id) REFERENCES contrato_general(id)
);
CREATE INDEX idx_migracion_registro_legado_migracion_lote_id ON migracion_registro_legado(migracion_lote_id);
CREATE INDEX idx_migracion_registro_legado_tabla_origen_llave_origen ON migracion_registro_legado(tabla_origen, llave_origen);
CREATE INDEX idx_migracion_registro_legado_contrato_general_id ON migracion_registro_legado(contrato_general_id);

-- ---------------------------------------------------------------------
-- Comentarios
-- ---------------------------------------------------------------------
COMMENT ON TABLE migracion_lote IS 'Apoyo a la migración. Cada ejecución de la carga de ARGO v1 al modelo v2 (ensayo o definitiva): permite saber qué ejecución creó cada correspondencia y cada registro legado';
COMMENT ON COLUMN migracion_lote.id IS 'Identificador del lote';
COMMENT ON COLUMN migracion_lote.nombre IS 'Nombre único del lote, por ejemplo ensayo-01 o produccion';
COMMENT ON COLUMN migracion_lote.descripcion IS 'Descripción libre del lote';
COMMENT ON COLUMN migracion_lote.fuente IS 'Origen de los datos, por ejemplo ARGO v1 producción, pg_dump de una fecha';
COMMENT ON COLUMN migracion_lote.estado IS 'Estado de la ejecución: EN_CURSO, FINALIZADO, FALLIDO o REVERTIDO';
COMMENT ON COLUMN migracion_lote.fecha_inicio IS 'Inicio de la ejecución';
COMMENT ON COLUMN migracion_lote.fecha_fin IS 'Fin de la ejecución; nulo mientras está en curso';
COMMENT ON COLUMN migracion_lote.usuario IS 'Usuario de base de datos que ejecutó la carga';
COMMENT ON COLUMN migracion_lote.activo IS 'Borrado lógico';
COMMENT ON COLUMN migracion_lote.fecha_creacion IS 'Fecha de creación del registro';
COMMENT ON COLUMN migracion_lote.fecha_modificacion IS 'Fecha de la última modificación del registro';

COMMENT ON TABLE migracion_correspondencia IS 'Apoyo a la migración. Relación entre la llave de cada fila migrada de ARGO v1 y el id que recibió en el modelo v2';
COMMENT ON COLUMN migracion_correspondencia.id IS 'Identificador de la correspondencia';
COMMENT ON COLUMN migracion_correspondencia.migracion_lote_id IS 'Lote que creó la correspondencia';
COMMENT ON COLUMN migracion_correspondencia.tabla_origen IS 'Tabla de ARGO v1 calificada con su esquema, por ejemplo argo.contrato_general';
COMMENT ON COLUMN migracion_correspondencia.llave_origen IS 'Llave primaria de la fila en ARGO v1 como texto; las compuestas se separan con | (numero_contrato|vigencia)';
COMMENT ON COLUMN migracion_correspondencia.tabla_destino IS 'Tabla del modelo v2 donde quedó la fila';
COMMENT ON COLUMN migracion_correspondencia.id_destino IS 'id de la fila en tabla_destino. Sin FK física porque apunta a varias tablas';
COMMENT ON COLUMN migracion_correspondencia.contrato_general_id IS 'Contrato v2 al que pertenece la fila migrada, para consultar todo lo migrado de un contrato';
COMMENT ON COLUMN migracion_correspondencia.observacion IS 'Observación de la carga, por ejemplo la regla de transformación aplicada';
COMMENT ON COLUMN migracion_correspondencia.activo IS 'Borrado lógico';
COMMENT ON COLUMN migracion_correspondencia.fecha_creacion IS 'Fecha de creación del registro';
COMMENT ON COLUMN migracion_correspondencia.fecha_modificacion IS 'Fecha de la última modificación del registro';

COMMENT ON TABLE migracion_homologacion IS 'Apoyo a la migración. Equivalencia entre un valor de ARGO v1 y el id que le corresponde en el modelo v2 (Parámetros CRUD u OIKOS)';
COMMENT ON COLUMN migracion_homologacion.id IS 'Identificador de la homologación';
COMMENT ON COLUMN migracion_homologacion.tabla_origen IS 'Tabla o columna de ARGO v1 de donde sale el valor, por ejemplo argo.parametros o argo.contrato_general.sede_solicitante';
COMMENT ON COLUMN migracion_homologacion.valor_origen IS 'Valor o id en ARGO v1, como texto';
COMMENT ON COLUMN migracion_homologacion.descripcion_origen IS 'Descripción del valor en ARGO v1, para revisión del analista';
COMMENT ON COLUMN migracion_homologacion.columna_destino IS 'Columna del modelo v2 que recibe el valor, por ejemplo contrato_general.tipo_compromiso_id';
COMMENT ON COLUMN migracion_homologacion.tipo_parametro_id IS 'Parámetros CRUD, tipo de parámetro de la columna destino; nulo si el destino no es Parámetros CRUD';
COMMENT ON COLUMN migracion_homologacion.valor_destino IS 'id en el sistema destino (Parámetros CRUD u OIKOS, según columna_destino). Nulo = sin homologar: la carga se detiene';
COMMENT ON COLUMN migracion_homologacion.observacion IS 'Observación del analista sobre la equivalencia';
COMMENT ON COLUMN migracion_homologacion.activo IS 'Borrado lógico';
COMMENT ON COLUMN migracion_homologacion.fecha_creacion IS 'Fecha de creación del registro';
COMMENT ON COLUMN migracion_homologacion.fecha_modificacion IS 'Fecha de la última modificación del registro';

COMMENT ON TABLE migracion_registro_legado IS 'Apoyo a la migración. Solo los datos de ARGO v1 que no caben en el modelo v2: la fila completa en JSON y el motivo. Contiene datos personales: retención y acceso por validar con el DBA';
COMMENT ON COLUMN migracion_registro_legado.id IS 'Identificador del registro legado';
COMMENT ON COLUMN migracion_registro_legado.migracion_lote_id IS 'Lote que guardó el registro';
COMMENT ON COLUMN migracion_registro_legado.tabla_origen IS 'Tabla de ARGO v1 calificada con su esquema';
COMMENT ON COLUMN migracion_registro_legado.llave_origen IS 'Llave primaria de la fila en ARGO v1 como texto (mismo formato que migracion_correspondencia.llave_origen)';
COMMENT ON COLUMN migracion_registro_legado.contrato_general_id IS 'Contrato v2 relacionado; nulo para catálogos y huérfanos';
COMMENT ON COLUMN migracion_registro_legado.motivo IS 'Por qué no pasó completo: SIN_CORRESPONDENCIA, REGISTRO_ADICIONAL, PERDIDA_PRECISION, EXCEDE_LONGITUD, HUERFANO, DUPLICADO o CATALOGO_LEGADO';
COMMENT ON COLUMN migracion_registro_legado.columnas IS 'Columnas afectadas, separadas por coma; nulo = fila completa';
COMMENT ON COLUMN migracion_registro_legado.datos_origen IS 'Fila completa de ARGO v1 (row_to_json), sin transformar';
COMMENT ON COLUMN migracion_registro_legado.activo IS 'Borrado lógico';
COMMENT ON COLUMN migracion_registro_legado.fecha_creacion IS 'Fecha de creación del registro';
COMMENT ON COLUMN migracion_registro_legado.fecha_modificacion IS 'Fecha de la última modificación del registro';
