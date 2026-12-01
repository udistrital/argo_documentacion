# Diccionario de datos — tablas adicionales de migración (#421)

Tablas de apoyo a la migración, en el esquema `gestion_contractual` con el prefijo `migracion_`. Generado con `scripts/genera_diccionario.py` desde `ddl/tablas-adicionales.sql`.

## `gestion_contractual.migracion_lote`

Apoyo a la migración. Cada ejecución de la carga de ARGO v1 al modelo v2 (ensayo o definitiva): permite saber qué ejecución creó cada correspondencia y cada registro legado

| Columna | Tipo | Nulo | Default | Restricción | Descripción | Origen ARGO v1 |
|---|---|---|---|---|---|---|
| id | serial | No |  | pk_migracion_lote | Identificador del lote | Generado por la carga |
| nombre | varchar(100) | No |  | uq_nombre_migracion_lote | Nombre único del lote, por ejemplo ensayo-01 o produccion | Lo asigna quien ejecuta la carga |
| descripcion | varchar(500) | Sí |  |  | Descripción libre del lote | — |
| fuente | varchar(250) | No |  |  | Origen de los datos, por ejemplo ARGO v1 producción, pg_dump de una fecha | Identificación del respaldo o dump de ARGO v1 usado |
| estado | varchar(20) | No | 'EN_CURSO' | ck_estado_migracion_lote | Estado de la ejecución: EN_CURSO, FINALIZADO, FALLIDO o REVERTIDO | Generado por la carga |
| fecha_inicio | timestamp | No | now() | ck_fecha_fin_migracion_lote | Inicio de la ejecución | Generado por la carga |
| fecha_fin | timestamp | Sí |  | ck_fecha_fin_migracion_lote | Fin de la ejecución; nulo mientras está en curso | Generado por la carga |
| usuario | varchar(63) | No |  |  | Usuario de base de datos que ejecutó la carga | current_user de la sesión de carga |
| activo | boolean | No | true |  | Borrado lógico | Generado por la carga |
| fecha_creacion | timestamp | No | now() |  | Fecha de creación del registro | Generado por la carga |
| fecha_modificacion | timestamp | No | now() |  | Fecha de la última modificación del registro | Generado por la carga |

## `gestion_contractual.migracion_correspondencia`

Apoyo a la migración. Relación entre la llave de cada fila migrada de ARGO v1 y el id que recibió en el modelo v2

| Columna | Tipo | Nulo | Default | Restricción | Descripción | Origen ARGO v1 |
|---|---|---|---|---|---|---|
| id | serial | No |  | pk_migracion_correspondencia | Identificador de la correspondencia | Generado por la carga |
| migracion_lote_id | integer | No |  | fk_migracion_correspondencia_migracion_lote, idx_migracion_correspondencia_migracion_lote_id | Lote que creó la correspondencia | Generado por la carga |
| tabla_origen | varchar(127) | No |  | uq_llave_origen_migracion_correspondencia | Tabla de ARGO v1 calificada con su esquema, por ejemplo argo.contrato_general | Nombre de la tabla v1 (argo.contrato_general, argo.contrato_suscrito, argo.contrato_estado, argo.contrato_disponibilidad, argo.registro_presupuestal_disponibilidad, argo.poliza, argo.amparo_poliza, argo.amparo_contrato, argo.acta_inicio, argo.contrato_arrendamiento) |
| llave_origen | varchar(100) | No |  | uq_llave_origen_migracion_correspondencia | Llave primaria de la fila en ARGO v1 como texto; las compuestas se separan con \| (numero_contrato\|vigencia) | PK v1: numero_contrato\|vigencia en contrato_general; id, id_poliza o consecutivo_contrato_suscrito en las demás |
| tabla_destino | varchar(63) | No |  | uq_llave_origen_migracion_correspondencia, ck_tabla_destino_migracion_correspondencia, idx_migracion_correspondencia_tabla_destino_id_destino | Tabla del modelo v2 donde quedó la fila | Tabla v2 donde quedó la fila |
| id_destino | integer | No |  | idx_migracion_correspondencia_tabla_destino_id_destino | id de la fila en tabla_destino. Sin FK física porque apunta a varias tablas | id generado en v2 |
| contrato_general_id | integer | Sí |  | fk_migracion_correspondencia_contrato_general, idx_migracion_correspondencia_contrato_general_id | Contrato v2 al que pertenece la fila migrada, para consultar todo lo migrado de un contrato | Contrato v2 resuelto con numero_contrato\|vigencia de v1 |
| observacion | varchar(500) | Sí |  |  | Observación de la carga, por ejemplo la regla de transformación aplicada | — |
| activo | boolean | No | true |  | Borrado lógico | Generado por la carga |
| fecha_creacion | timestamp | No | now() |  | Fecha de creación del registro | Generado por la carga |
| fecha_modificacion | timestamp | No | now() |  | Fecha de la última modificación del registro | Generado por la carga |

## `gestion_contractual.migracion_homologacion`

Apoyo a la migración. Equivalencia entre un valor de ARGO v1 y el id que le corresponde en el modelo v2 (Parámetros CRUD u OIKOS)

| Columna | Tipo | Nulo | Default | Restricción | Descripción | Origen ARGO v1 |
|---|---|---|---|---|---|---|
| id | serial | No |  | pk_migracion_homologacion | Identificador de la homologación | Generado por la carga |
| tabla_origen | varchar(127) | No |  | uq_valor_origen_migracion_homologacion | Tabla o columna de ARGO v1 de donde sale el valor, por ejemplo argo.parametros o argo.contrato_general.sede_solicitante | argo.parametros, argo.estado_contrato, argo.tipo_contrato, argo.cargo_supervisor_temporal, argo.ordenadores; columnas de texto o código de argo.contrato_general (sede_solicitante, dependencia_solicitante, unidad_ejecutora, vigencia) |
| valor_origen | varchar(100) | No |  | uq_valor_origen_migracion_homologacion | Valor o id en ARGO v1, como texto | id o valor en v1 (parametros.id_parametro, estado_contrato.id, texto de sede o dependencia…) |
| descripcion_origen | varchar(250) | Sí |  |  | Descripción del valor en ARGO v1, para revisión del analista | parametros.descripcion, estado_contrato.nombre_estado, tipo_contrato.tipo_contrato… |
| columna_destino | varchar(127) | No |  | uq_valor_origen_migracion_homologacion, idx_migracion_homologacion_columna_destino | Columna del modelo v2 que recibe el valor, por ejemplo contrato_general.tipo_compromiso_id | Columna *_id de v2 (26 hacia Parámetros CRUD; sede y dependencia solicitante legado hacia OIKOS) |
| tipo_parametro_id | integer | Sí |  |  | Parámetros CRUD, tipo de parámetro de la columna destino; nulo si el destino no es Parámetros CRUD | Lo define el analista |
| valor_destino | integer | Sí |  |  | id en el sistema destino (Parámetros CRUD u OIKOS, según columna_destino). Nulo = sin homologar: la carga se detiene | Lo define el analista |
| observacion | varchar(500) | Sí |  |  | Observación del analista sobre la equivalencia | — |
| activo | boolean | No | true |  | Borrado lógico | Generado por la carga |
| fecha_creacion | timestamp | No | now() |  | Fecha de creación del registro | Generado por la carga |
| fecha_modificacion | timestamp | No | now() |  | Fecha de la última modificación del registro | Generado por la carga |

## `gestion_contractual.migracion_registro_legado`

Apoyo a la migración. Solo los datos de ARGO v1 que no caben en el modelo v2: la fila completa en JSON y el motivo. Contiene datos personales: retención y acceso por validar con el DBA

| Columna | Tipo | Nulo | Default | Restricción | Descripción | Origen ARGO v1 |
|---|---|---|---|---|---|---|
| id | serial | No |  | pk_migracion_registro_legado | Identificador del registro legado | Generado por la carga |
| migracion_lote_id | integer | No |  | fk_migracion_registro_legado_migracion_lote, idx_migracion_registro_legado_migracion_lote_id | Lote que guardó el registro | Generado por la carga |
| tabla_origen | varchar(127) | No |  | uq_llave_origen_migracion_registro_legado, idx_migracion_registro_legado_tabla_origen_llave_origen | Tabla de ARGO v1 calificada con su esquema | Tabla v1 de la fila conservada (lugar_ejecucion, contrato_suscrito, supervisor_contrato, ordenadores, ordenador_gasto, contrato_general…) |
| llave_origen | varchar(100) | No |  | uq_llave_origen_migracion_registro_legado, idx_migracion_registro_legado_tabla_origen_llave_origen | Llave primaria de la fila en ARGO v1 como texto (mismo formato que migracion_correspondencia.llave_origen) | PK v1 de la fila conservada |
| contrato_general_id | integer | Sí |  | fk_migracion_registro_legado_contrato_general, idx_migracion_registro_legado_contrato_general_id | Contrato v2 relacionado; nulo para catálogos y huérfanos | Contrato v2 relacionado (vía migracion_correspondencia) |
| motivo | varchar(30) | No |  | uq_llave_origen_migracion_registro_legado, ck_motivo_migracion_registro_legado | Por qué no pasó completo: SIN_CORRESPONDENCIA, REGISTRO_ADICIONAL, PERDIDA_PRECISION, EXCEDE_LONGITUD, HUERFANO, DUPLICADO o CATALOGO_LEGADO | Lo asigna la regla de carga (reglas-migracion.md §5) |
| columnas | varchar(500) | Sí |  |  | Columnas afectadas, separadas por coma; nulo = fila completa | Columnas v1 que no pasaron completas |
| datos_origen | jsonb | No |  |  | Fila completa de ARGO v1 (row_to_json), sin transformar | row_to_json de la fila v1 completa |
| activo | boolean | No | true |  | Borrado lógico | Generado por la carga |
| fecha_creacion | timestamp | No | now() |  | Fecha de creación del registro | Generado por la carga |
| fecha_modificacion | timestamp | No | now() |  | Fecha de la última modificación del registro | Generado por la carga |

## Restricciones únicas: columnas que cubre cada una

El nombre de una restricción única muestra solo su columna principal (mismo criterio que `uq_consecutivo_elaboracion_contrato_general` en el modelo v2). Estas son las columnas que cubre de verdad:

| Tabla | Restricción | Columnas que cubre |
|---|---|---|
| migracion_lote | uq_nombre_migracion_lote | nombre |
| migracion_correspondencia | uq_llave_origen_migracion_correspondencia | tabla_origen, llave_origen, tabla_destino |
| migracion_homologacion | uq_valor_origen_migracion_homologacion | tabla_origen, valor_origen, columna_destino |
| migracion_registro_legado | uq_llave_origen_migracion_registro_legado | tabla_origen, llave_origen, motivo |
