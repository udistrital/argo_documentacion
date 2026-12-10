# Matriz de correspondencia ARGO v1 → modelo v2 — #421

Estado: propuesta sin validar por el analista, el LT ni el DBA. Tipos de v1 **provisionales** hasta el `pg_dump --schema-only` del ambiente de pruebas de ARGO v1, insumo de la etapa de scripts de carga.

**En cifras** (columnas de v1 de las 17 tablas de las secciones 1 a 15): 170 columnas · 119 con destino (37 DIRECTO, 56 TRANSF, 26 PARAM) · 32 SIN CORR · 14 DESCARTABLE · 5 POR CONFIRMAR. Una fila que agrupa varias columnas cuenta cada columna. Listado por tabla en `tablas-v1-sin-destino.md`.

**Fuentes**
- v1, columnas: diagrama DBeaver del LT (argo_documentacion#356, comentario 5875470579). Tipo = categoría del icono: `N` número, `T` texto, `F` fecha, `B` booleano.
- v1, tipos Go y `null`: `udistrital/administrativa_amazon_api@31529276` `models/*.go` (2024-11-14).
- v2: `udistrital/gestion_contractual_crud`, develop `4bb8dd1`, `database/gestion_contractual.sql` (sin cambios desde `7a988cf`, 18/11; esquema `gestion_contractual`).

**Clases**: DIRECTO · TRANSF (transformación) · PARAM (homologación a `parametros_crud`) · SIN CORR (se conserva en tabla adicional) · DESCARTABLE (con justificación) · POR CONFIRMAR.

**Notación**: `ctr(numero_contrato, vigencia)` = el `contrato_general_id` v2 que se obtiene en `migracion_correspondencia` con la llave v1 del contrato. `RL` = `migracion_registro_legado`. `HOM` = `migracion_homologacion`.

---

## 1. `argo.contrato_general` → `contrato_general` (+ `ordenador_contrato`, `supervisor_contrato`, `convenio`)

PK v1 compuesta (`numero_contrato`, `vigencia`) → PK v2 `id` serial. Correspondencia: `migracion_correspondencia(tabla_origen='argo.contrato_general', llave_origen='<numero_contrato>|<vigencia>', tabla_destino='contrato_general', id_destino=id)`.

| Origen v1 | Tipo v1 (diag / Go) | Destino v2 | Tipo v2 | Regla | Clase |
|---|---|---|---|---|---|
| numero_contrato (PK) | T / string | consecutivo_elaboracion | varchar(50) | Copia; si supera 50 → bloquea | POR CONFIRMAR (¿es el consecutivo o el número oficial?) |
| vigencia (PK) | N / int | vigencia_id | integer | Año → id del parámetro Vigencia vía HOM | PARAM |
| objeto_contrato | T / string null | objeto | varchar | Copia | DIRECTO |
| plazo_ejecucion | N / int | plazo_ejecucion | integer | Copia | DIRECTO |
| unidad_ejecucion | N / fk parametros | unidad_ejecucion_id | integer | HOM tipo 7 | PARAM |
| forma_pago | N / fk parametros | medio_pago_id | integer | HOM tipo 127 | PARAM · POR CONFIRMAR semántica |
| descripcion_forma_pago | T / string | modo_pago | varchar | Copia | DIRECTO · POR CONFIRMAR |
| ordenador_gasto | **T** / **int** | ordenador_contrato.ordenador_argo_id / ordenador_sicapital_id | integer | Crea 1 fila en `ordenador_contrato`; tipo de origen discrepante | TRANSF · POR CONFIRMAR (¿apunta a `ordenadores.id` u `ordenador_gasto.id_ordenador`?) |
| clausula_registro_presupuestal | B / bool null | clausula_registro_presupuestal | boolean | Copia | DIRECTO |
| sede_solicitante | T / string null | sede_solicitante_legado_id | **integer** | HOM: texto v1 → id de sede en OIKOS (`columna_destino='contrato_general.sede_solicitante_legado_id'`) | TRANSF (HOM) |
| dependencia_solicitante | T / string null | dependencia_solicitante_legado_id | **integer** | HOM: texto v1 → id de dependencia en OIKOS | TRANSF (HOM) |
| contratista | N / int | proveedor_numero_documento | varchar(20) | Busca `agora.informacion_proveedor.num_documento` por id; sin match → RL (`HUERFANO`) | TRANSF |
| (agora.informacion_proveedor.tipopersona) | T | tipo_persona_id | integer | HOM tipo 132 | PARAM |
| clase_contratista | N / int | clase_proveedor_id | integer | HOM tipo 120 | PARAM |
| valor_contrato | N / float64 | valor_pesos | numeric(20,7) | Copia; >13 enteros → bloquea | TRANSF |
| valor_contrato_me | N / float64 null (numeric(16,3) según #396) | valor_contrato_me | numeric(20,7) | Copia | DIRECTO |
| valor_tasa_cambio | N / float64 null (numeric(15,10) según #396) | valor_tasa_cambio | numeric(20,7) | Redondea a 7; si cambia el valor → original a RL (`PERDIDA_PRECISION`) | TRANSF |
| justificacion | T / string | justificacion | varchar | Copia | DIRECTO |
| condiciones | T / string | condiciones | varchar | Copia | DIRECTO |
| actividades | T / — (solo diagrama) | actividades | varchar | Copia | DIRECTO |
| observaciones | T / string null | observaciones | varchar(1000) | Si >1000 → texto completo a RL (`EXCEDE_LONGITUD`) y se trunca | TRANSF |
| unidad_ejecutora | N / int | unidad_ejecutora_id | integer NOT NULL | HOM tipo 146 (6818/6819); nulo → bloquea | PARAM |
| fecha_registro | F / date | fecha_creacion | timestamp | date → timestamp 00:00 | TRANSF |
| tipologia_contrato | N / int | tipologia_especifica_id | integer | HOM tipo 114 | PARAM · POR CONFIRMAR |
| tipo_contrato | N / fk tipo_contrato | tipo_contrato_id | integer | HOM tipo 112 desde `argo.tipo_contrato` | PARAM |
| tipo_compromiso | N / int | tipo_compromiso_id | integer | HOM tipo 111 | PARAM |
| modalidad_seleccion | N / int | modalidad_seleccion_id | integer | HOM tipo 115 | PARAM |
| procedimiento | N / int | procedimiento_id | integer | HOM tipo 117 | PARAM |
| regimen_contratacion | N / int | regimen_contratacion_id | integer | HOM tipo 116 | PARAM |
| tipo_gasto | N / int | tipo_gasto_id | integer | HOM tipo 123 | PARAM |
| tema_gasto_inversion | N / int | tema_gasto_inversion_id | integer | HOM tipo 126 | PARAM |
| origen_presupueso (sic) | N / int | origen_presupuesto_id | integer | HOM tipo 125 | PARAM |
| origen_recursos | N / int | origen_recursos_id | integer | HOM tipo 124 | PARAM |
| tipo_moneda | N / int | tipo_moneda_id | integer | HOM tipo 122 | PARAM |
| tipo_control | N / int null | tipo_control_id | integer | HOM tipo 119 | PARAM |
| supervisor | N / fk supervisor_contrato | supervisor_contrato (fila nueva) | — | Ver §4 | TRANSF |
| convenio | T / string null | convenio (fila nueva: nombre, vigencia) | varchar(250) / integer | Busca `argo.convenio` por `NUMERO_PRO`; sin match → solo `nombre` = valor v1 | TRANSF · POR CONFIRMAR |
| numero_constancia | N / int null | — | — | A RL | SIN CORR |
| estado | B / bool null | activo | boolean | `coalesce(estado, true)` | TRANSF · POR CONFIRMAR significado |
| lugar_ejecucion | N / fk lugar_ejecucion | — | — | La fila de `lugar_ejecucion` va a RL ligada al contrato (§13) | SIN CORR |
| especificaciones_tecnicas | T / — (solo diagrama) | especificacion_tecnica.descripcion (1 fila) | varchar | Si no es nulo, crea 1 fila | TRANSF · POR CONFIRMAR |
| clausulas_contractuales | T / — (solo diagrama) | — | — | A RL (las cláusulas viven hoy en clausulas_paragrafos_crud) | SIN CORR |
| usuario | T / — (solo diagrama) | usuario_legado | varchar(15) | Si >15 → completo a RL (`EXCEDE_LONGITUD`) | TRANSF |
| numero_cdp | — / int (solo Beego) | — | — | Redundante con `contrato_disponibilidad` | DESCARTABLE (si se confirma que existe y coincide) |
| resgistro_presupuestal (sic) | — / int null (solo Beego) | — | — | Redundante con `registro_presupuestal_disponibilidad` | DESCARTABLE (ídem) |
| numero_solicitud_necesidad | — / int (solo Beego) | — | — | A RL (traza hacia necesidades) | SIN CORR |

Columnas v2 sin origen directo: `perfil_contratista_id` (¿`contrato_cps.perfil`?), `fecha_suscripcion_estudio` (¿`estudio_documento_pre*.fecha_suscripcion`?), `aplica_poliza` (derivable: existe póliza), `fecha_inicial`/`fecha_final` (derivables de `acta_inicio`), `fecha_suscripcion` y `numero_contrato` (de `contrato_suscrito`, §2), `dependencia_solicitante_id`, `usuario_id`, `usuario_rol` (nulos).

**Discrepancia de fuentes**: `actividades`, `especificaciones_tecnicas`, `clausulas_contractuales` y `usuario` solo están en el diagrama; `numero_cdp`, `resgistro_presupuestal` y `numero_solicitud_necesidad` solo en Beego. El dump lo resuelve.

## 2. `argo.contrato_suscrito` → `contrato_general`

| Origen v1 | Tipo v1 | Destino v2 | Tipo v2 | Regla | Clase |
|---|---|---|---|---|---|
| consecutivo_contrato_suscrito (PK) | N / int | correspondencia (`tabla_destino='contrato_general'`) | — | Traza | TRANSF |
| numero_contrato, vigencia | T,N / fk | (llave para ubicar el contrato) | — | ctr() | TRANSF |
| numero_contrato_suscrito | T / string null | contrato_general.numero_contrato | varchar(50) | Fila más reciente por contrato; las demás a RL (`REGISTRO_ADICIONAL`) | TRANSF |
| fecha_suscripcion | F / date null | contrato_general.fecha_suscripcion | date | Ídem | DIRECTO |
| fecha_registro | F / date null | — | — | Va en RL con la fila | SIN CORR |
| usuario | T / string null | — | — | Ídem | SIN CORR |

## 3. `argo.contrato_estado` (+ catálogo `argo.estado_contrato`) → `estado_contrato`

| Origen v1 | Tipo v1 | Destino v2 | Tipo v2 | Regla | Clase |
|---|---|---|---|---|---|
| id (PK) | N / int auto | correspondencia | — | Traza | TRANSF |
| numero_contrato, vigencia | T,N | contrato_general_id | integer NOT NULL | ctr(); sin contrato → RL (`HUERFANO`) | TRANSF |
| estado → estado_contrato.nombre_estado | N fk / T | estado_parametro_id | integer | HOM `argo.estado_contrato` → tipo 137 | PARAM |
| — | — | estado_interno_parametro_id | integer | Nulo (v1 no distingue estado interno) | — |
| fecha_registro | F / timestamp | fecha_evento · fecha_creacion | date · timestamp | Copia en ambas | TRANSF |
| — | — | actual | boolean NOT NULL | `true` solo para la fila más reciente del contrato | TRANSF |
| usuario | T / string null | usuario_id | **integer NOT NULL** | **Conflicto**: v1 guarda el login; v2 exige un id. Propuesta: id técnico de "usuario migración" y login a RL | POR CONFIRMAR |
| estado_contrato.fecha_registro | F | — | — | Catálogo | DESCARTABLE (queda en HOM) |

## 4. `argo.supervisor_contrato` (maestro en v1) → `supervisor_contrato` (por contrato en v2)

En v1 es un maestro referenciado desde `contrato_general.supervisor`; en v2 hay una fila por contrato. Correspondencia: llave del **contrato** → `tabla_destino='supervisor_contrato'`.

| Origen v1 | Tipo v1 | Destino v2 | Tipo v2 | Regla | Clase |
|---|---|---|---|---|---|
| id (PK) | N / int | — | — | El maestro completo va a RL una vez (`CATALOGO_LEGADO`) | SIN CORR |
| documento | N / int | documento | integer | Copia | DIRECTO |
| (Terceros por documento) | — | supervisor_id | integer | Consulta a Terceros; sin match → nulo | TRANSF |
| digito_verificacion | N / int null | digito_verificacion | integer | Copia | DIRECTO |
| cargo | T / string | cargo_legado | varchar(250) | Copia; >250 bloquea (prueba de la #396) | DIRECTO |
| sede_supervisor | T / string null | sede_legado | varchar(50) | >50 → RL (`EXCEDE_LONGITUD`) | TRANSF |
| dependencia_supervisor | T / string null | dependencia_legado | varchar(50) | Ídem | TRANSF |
| cargo_id | N / fk cargo_supervisor_temporal | cargo_id | integer | HOM | PARAM |
| nombre | T / string | — | — | Se consulta en Terceros; el original queda en RL | SIN CORR |
| tipo, estado, fecha_inicio, fecha_fin | N,B,F,F | — | — | En RL (periodo de supervisión) | SIN CORR |
| — | — | dependencia_id | integer | Nulo | — |

## 5. `argo.ordenadores` / `argo.ordenador_gasto` → `ordenador_contrato`

| Origen v1 | Tipo v1 | Destino v2 | Tipo v2 | Regla | Clase |
|---|---|---|---|---|---|
| ordenadores.id | N / int | ordenador_argo_id | integer | Copia (lo indica el COMMENT v2) | DIRECTO |
| ordenadores.id_ordenador | N / int null | ordenador_sicapital_id | integer | Copia (ídem) | DIRECTO |
| ordenadores.info_resolucion | T / string null | resolucion | varchar(250) | >250 → RL | TRANSF |
| ordenadores.documento | N / int null | documento_identidad | varchar(20) | int → texto | TRANSF |
| (Terceros por documento) | — | tercero_id | integer | Consulta a Terceros | TRANSF |
| ordenadores.rol_id | N / int null | cargo_id | integer | HOM | PARAM · POR CONFIRMAR |
| ordenadores.nombre_ordenador, rol_ordenador, id_ciudad, fecha_inicio, fecha_fin, estado | T,T,N,F,F,B | — | — | Maestro completo a RL (`CATALOGO_LEGADO`): `ordenador_argo_id` quedaría colgando si v1 se apaga | SIN CORR |
| ordenador_gasto.* (id_ordenador, nombre_ordenador, correo_ordenador, estado) | N,T,T,N | — | — | Ídem | SIN CORR · POR CONFIRMAR uso |

## 6. `argo.contrato_disponibilidad` → `disponibilidad_presupuestal`

| Origen v1 | Tipo v1 | Destino v2 | Tipo v2 | Regla | Clase |
|---|---|---|---|---|---|
| id (PK) | N / int auto | correspondencia | — | Traza | TRANSF |
| numero_contrato, vigencia | T,N | contrato_general_id | integer NOT NULL | ctr(); huérfano → RL | TRANSF |
| numero_cdp | N / int null | numero_cdp_id | integer | Copia | DIRECTO |
| vigencia_cdp | N / int null | vigencia_cdp_id | integer | Año → HOM Vigencia (o copia, según cómo lo use el MF) | PARAM · POR CONFIRMAR |
| fecha_registro | F / date null | fecha_registro | date | Copia | DIRECTO |
| estado | B / bool null | activo | boolean | `coalesce(estado, true)` | TRANSF |
| — | — | valor_a_tomar | numeric(20,7) | Nulo (no existe en v1) | — |

## 7. `argo.registro_presupuestal_disponibilidad` → `registro_presupuestal`

| Origen v1 | Tipo v1 | Destino v2 | Tipo v2 | Regla | Clase |
|---|---|---|---|---|---|
| id (PK) | N / int | correspondencia | — | Traza | TRANSF |
| id_disponibilidad_contrato | N / fk | disponibilidad_presupuestal_id | integer NOT NULL | vía correspondencia de §6; huérfano → RL | TRANSF |
| registro_presupuestal | N / int null | numero_registro_presupuestal | integer | Copia | DIRECTO |
| vigencia_rp | N / int null | vigencia_rp_id | integer | Igual que vigencia_cdp | PARAM · POR CONFIRMAR |
| fecha_registro | F / date null | fecha_registro | date | Copia | DIRECTO |
| estado | B / bool null | activo | boolean | `coalesce(estado, true)` | TRANSF |

## 8. `argo.poliza` → `poliza`

| Origen v1 | Tipo v1 | Destino v2 | Tipo v2 | Regla | Clase |
|---|---|---|---|---|---|
| id_poliza (PK) | N / int | correspondencia | — | Traza | TRANSF |
| numero_contrato, vigencia | T,N | contrato_general_id | integer NOT NULL | ctr(); huérfano → RL | TRANSF |
| numero_poliza | T / string | numero_poliza | varchar(50) | >50 → bloquea | DIRECTO |
| entidad_aseguradora | N / int | entidad_aseguradora_id | integer | HOM (tipo por confirmar) | PARAM |
| descripcion_poliza | T / string | descripcion | varchar | Copia | DIRECTO |
| fecha_inicio, fecha_fin | F / date | fecha_inicio, fecha_fin | date | Copia | DIRECTO |
| fecha_expedicion | F / — (solo diagrama) | fecha_expedicion | date | Copia | DIRECTO |
| fecha_aprobacion | F / date | fecha_aprobacion | date | Copia | DIRECTO |
| usuario | T / string | usuario_legado | varchar(15) | >15 → RL | TRANSF |
| fecha_registro | F / date | fecha_creacion | timestamp | date → timestamp | TRANSF |
| estado | B / bool | activo | boolean | No se crea `estado_poliza` (exige estado_parametro_id y usuario_id NOT NULL; estados por definir) | TRANSF · POR CONFIRMAR |

## 9. `argo.amparo_poliza` → `amparo_poliza`

| Origen v1 | Tipo v1 | Destino v2 | Tipo v2 | Regla | Clase |
|---|---|---|---|---|---|
| id (PK) | N / int | correspondencia | — | Traza | TRANSF |
| poliza | N / fk | poliza_id · contrato_general_id | integer | vía correspondencia de §8; el contrato se toma de la póliza | TRANSF |
| amparo | N / int null | amparo_id | **integer NOT NULL** | HOM tipo 118. Si es nulo: **decisión del LT** (opción A: no se carga y va a RL; opción B: HOM a un parámetro "sin clasificar"). Ver reglas-migracion.md §6.2 | PARAM · POR CONFIRMAR |
| tipo_valor_amparo | N / int null | tipo_valor_amparo_id | integer | HOM | PARAM |
| unidad_amparo | N / float64 | suficiencia | numeric(20,7) | Copia | TRANSF · POR CONFIRMAR (¿suficiencia o valor?) |
| fecha_inicio | F / date null | fecha_inicio | date | Copia | DIRECTO |
| fecha_final | F / date null | fecha_fin | date | Copia (renombre) | DIRECTO |
| estado | B / bool null | activo | boolean | `coalesce(estado, true)` | TRANSF |

## 10. `argo.amparo_contrato` → `amparo_poliza` (sin póliza)

| Origen v1 | Tipo v1 | Destino v2 | Tipo v2 | Regla | Clase |
|---|---|---|---|---|---|
| id (PK) | N | correspondencia | — | Traza | TRANSF |
| numero_contrato, vigencia_contrato | T,N | contrato_general_id | integer NOT NULL | ctr() | TRANSF |
| tipo_amparo | N | amparo_id | integer NOT NULL | HOM tipo 118 | PARAM |
| suficiencia | N | suficiencia | numeric(20,7) | Copia | DIRECTO |
| vigencia | **T** | — | — | Tipo raro (texto); va a RL | SIN CORR · POR CONFIRMAR |
| — | — | poliza_id | integer | Nulo (amparo exigido antes de expedir la póliza) | — |

Riesgo: el mismo amparo puede quedar duplicado entre §9 y §10. Regla propuesta: si un contrato tiene el amparo en una póliza, la fila de `amparo_contrato` va a RL (`DUPLICADO`).

## 11. `argo.acta_inicio` → `acta_inicio`

| Origen v1 | Tipo v1 | Destino v2 | Tipo v2 | Regla | Clase |
|---|---|---|---|---|---|
| id (PK) | N / int auto | correspondencia | — | Traza | TRANSF |
| numero_contrato, vigencia | T,N | contrato_general_id | integer NOT NULL | ctr(); huérfano → RL | TRANSF |
| fecha_inicio, fecha_fin | F / date null | fecha_inicio, fecha_fin | date | Copia | DIRECTO |
| descripcion | T / string null | descripcion | varchar | Copia | DIRECTO |
| usuario | T / string null | usuario_legado | varchar(15) | >15 → RL | TRANSF |
| fecha_registro | F / timestamp | fecha_creacion | timestamp | Copia | DIRECTO |

## 12. `argo.contrato_arrendamiento` → `contrato_arrendamiento`

| Origen v1 | Tipo v1 | Destino v2 | Tipo v2 | Regla | Clase |
|---|---|---|---|---|---|
| id (PK) | N / int | correspondencia | — | Traza | TRANSF |
| numero_contrato, vigencia | T,N | contrato_general_id | integer NOT NULL UNIQUE | ctr(); 2.ª fila del mismo contrato → RL (`DUPLICADO`) | TRANSF |
| destinacion | T / string (varchar(5000) según #396) | destinacion | varchar(5000) | Copia | DIRECTO |
| plazo_pago_mensual, plazo_administracion, plazo_entrega | N / int | ídem | integer | Copia | DIRECTO |
| reajuste | T / string null | reajuste | varchar(255) | >255 → RL | TRANSF |
| valor_administracion, valor_arrendamiento | N / float64 (numeric(16,2) según #396) | ídem | numeric(20,7) | Copia | DIRECTO |

## 13. `argo.lugar_ejecucion` → (sin destino)

| Origen v1 | Tipo v1 | Destino v2 | Regla | Clase |
|---|---|---|---|---|
| id, direccion, sede, dependencia, ciudad | N,T,T,T,N | — | Fila completa a RL, ligada al contrato que la referencia; si ninguno la referencia → `HUERFANO` | SIN CORR (hallazgo H1, severidad alta en la #396) |

## 14. `argo.convenio` (catálogo estilo SiCapital, columnas en MAYÚSCULAS)

| Origen v1 | Destino v2 | Regla | Clase |
|---|---|---|---|
| NUMERO_PRO, NOMBRE, ANIO_PRO | convenio.nombre, convenio.vigencia | Solo para los convenios referenciados por `contrato_general.convenio` | TRANSF |
| CLAVE, NPE, OBJETO, ENTIDAD, CODIGO_TESORAL, FECHA_INICIO, FECHA_FINAL, SITUACION, UNIDAD, ESTADO, MODALIDAD | — | Catálogo de la fuente financiera; si es copia de SiCapital, se consulta allá | DESCARTABLE · POR CONFIRMAR (si no es copia → RL) |

## 15. `argo.especificacion_tecnica` → `especificacion_tecnica`

En v1 cuelga de `solicitud_necesidad`, no del contrato. Solo se llega al contrato por `contrato_general.numero_solicitud_necesidad` (columna que solo aparece en Beego).

| Origen v1 | Destino v2 | Regla | Clase |
|---|---|---|---|
| descripcion | descripcion | Copia | POR CONFIRMAR alcance |
| cantidad (float) | cantidad (integer) | Con decimales → RL (`PERDIDA_PRECISION`) | POR CONFIRMAR |
| valor | valor_unitario | Copia | POR CONFIRMAR |
| — | valor_total | `cantidad × valor` | POR CONFIRMAR |
| puc, catalogo, unidad, iva | — | A RL | SIN CORR |

Recomendación: dejarla fuera (es del módulo de necesidades) salvo que el LT diga lo contrario.

## 16. Tablas de v1 fuera de la matriz

| Tablas v1 | Motivo |
|---|---|
| adicion, reduccion, suspension, cesion, contrato_cancelado, cambio_supervisor, terminacion_anticipada, anulacion, modificacion_contractual, novedad_contractual, novedad_postcontractual | Novedades: fuera del modelo v2 por decisión del LT (02/12); sus filas van completas a RL. Se validan después con el área funcional y con producción |
| contrato_liquidado | Sin destino en v2; si entra → RL (por confirmar) |
| contrato, contrato_cps, idexud_proyecto, idexud_entidad, estudio_documento_pre* | Sin destino claro; si entran → RL |
| orden, item_contrato, servicio_contrato | Módulo de órdenes de compra y servicios |
| solicitud_necesidad y sus tablas hijas, marco_legal*, requisito_minimo | Módulo de necesidades |
| parametros, relacion_parametro, tipo_contrato, grupo_tipo_contrato, estado_contrato, cargo_supervisor_temporal, rol_ordenador | Catálogos: se usan solo para alimentar HOM |
| sedes_SIC, espaciosfisicos_SIC, dependencia_SIC, plantilla_minuta, parametro_minuta* | Catálogos de otros dominios (OIKOS / minuta) |
