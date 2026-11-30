# Reglas de migración ARGO v1 → modelo v2 — tablas adicionales (#421)

> [!IMPORTANT]
> Documento de diseño. **No ejecuta cambios en ninguna base de datos.** Las reglas sirven para escribir y revisar los scripts de carga, que son trabajo aparte.
> El origen (ARGO v1 en producción, esquemas `argo` y `administrativa`) y los módulos que entran están **por confirmar con el LT** (README, preguntas abiertas).

## 1. Prerrequisitos

| # | Prerrequisito | Responsable |
|---|---|---|
| P1 | `pg_dump --schema-only` de las tablas de contratación de ARGO v1 y conteo de filas, para reemplazar los tipos provisionales de la matriz | DBA |
| P2 | Esquema `gestion_contractual` creado con el DDL de develop y esquema `migracion` creado con `ddl/tablas-adicionales.sql` | DBA |
| P3 | `migracion.homologacion` completa: ningún valor de v1 presente en los datos queda sin `valor_destino` | Analista |
| P4 | Respaldo de la BD destino y ensayo completo en una BD descartable antes de la carga definitiva | DBA |
| P5 | Ventana sin escrituras en ARGO v1 durante la extracción definitiva | LT y DBA |

## 2. Orden de carga

Cada paso registra en `migracion.correspondencia` la llave v1 y el `id` v2 creado. Los `id` de v2 los genera la secuencia: **no se conservan los id de v1**.

| Paso | Qué se carga | Desde (v1) | Depende de |
|---|---|---|---|
| 0 | `lote_migracion` con estado `EN_CURSO` | — | P1–P4 |
| 1 | Verificación previa, solo lectura (§5): duplicados, huérfanos, longitudes, precisión y homologación completa. Si algo bloquea, el lote pasa a `FALLIDO` | todas | 0 |
| 2 | `contrato_general` | `contrato_general` + `contrato_suscrito` (número oficial y fecha de suscripción) + Ágora (`num_documento`, `tipopersona`) | 1 |
| 3 | `ordenador_contrato`, `supervisor_contrato`, `convenio` y `especificacion_tecnica` (1 fila por contrato, desde columnas de `contrato_general`) | `contrato_general`, `ordenadores`, `supervisor_contrato`, `convenio` | 2 |
| 4 | `estado_contrato` (`actual = true` solo en la fila más reciente del contrato) | `contrato_estado` + catálogo `estado_contrato` | 2 |
| 5 | `contrato_arrendamiento` | `contrato_arrendamiento` | 2 |
| 6 | `disponibilidad_presupuestal` y después `registro_presupuestal` | `contrato_disponibilidad`, `registro_presupuestal_disponibilidad` | 2 |
| 7 | `poliza`, después `amparo_poliza` desde `amparo_poliza` v1 y por último desde `amparo_contrato` | `poliza`, `amparo_poliza`, `amparo_contrato` | 2 |
| 8 | `acta_inicio` | `acta_inicio` | 2 |
| 9 | `registro_legado` con todo lo que no tuvo destino (§4) | `lugar_ejecucion`, maestros, filas adicionales, columnas sin destino | 2–8 |
| 10 | Verificación final (§7) y lote `FINALIZADO` | — | 9 |

## 3. Transformaciones transversales

| Tema | Regla |
|---|---|
| Llave del contrato | v1 usa PK compuesta (`numero_contrato`, `vigencia`). Se registra en `correspondencia.llave_origen` como `<numero_contrato>\|<vigencia>`, sin espacios ni ceros a la izquierda adicionales. Los hijos de v1 se resuelven con esa llave |
| Llaves simples | `llave_origen` = valor de la PK en texto (`id`, `id_poliza`, `consecutivo_contrato_suscrito`) |
| Parámetros | Toda columna v1 que apunte a `argo.parametros` u otro catálogo v1 se traduce con `homologacion` (`tabla_origen`, `valor_origen`, `columna_destino`) → `valor_destino`. Sin homologación, la carga se detiene |
| Sede y dependencia solicitante | Texto en v1, `integer` en v2 (`*_legado_id`, OIKOS). Se resuelven con `homologacion` (`tabla_origen = 'argo.contrato_general.sede_solicitante'` o `'…dependencia_solicitante'`, `valor_origen` = texto exacto de v1) |
| Montos | `numeric(20,7)`: admite 13 dígitos enteros. Un valor que no cabe bloquea la carga (paso 1) |
| Tasa de cambio | v1 `numeric(15,10)` (según #396) → v2 `numeric(20,7)`. Se redondea a 7 decimales; si el valor cambia, el original va a `registro_legado` (`PERDIDA_PRECISION`) |
| Textos con longitud | Si el texto v1 supera la longitud v2 (`observaciones` 1000, `usuario_legado` 15, `sede_legado` 50…), se guarda truncado en v2 y completo en `registro_legado` (`EXCEDE_LONGITUD`). Las columnas de identificación (`numero_poliza`, `consecutivo_elaboracion`, `cargo_legado`) **no** se truncan: bloquean |
| Fechas | `date` v1 → `timestamp` v2 a las 00:00 cuando el destino es `fecha_creacion` |
| `estado` booleano v1 | → `activo` con `coalesce(estado, true)`. **Por confirmar** con el analista que `estado` signifique vigencia del registro y no un estado de negocio |
| Usuario v1 (login) | → `usuario_legado` donde existe. Donde v2 exige `usuario_id integer NOT NULL` (`estado_contrato`, `estado_poliza`) se usa el id de un usuario técnico de migración (**pregunta para el LT**) y el login va a `registro_legado` |
| Proveedor | `contrato_general.contratista` (id en Ágora) → `proveedor_numero_documento` con `agora.informacion_proveedor.num_documento`; sin coincidencia → `registro_legado` (`HUERFANO`) y la columna queda nula |
| Fechas de auditoría | `fecha_creacion` = fecha de registro de v1 cuando existe; si no, la fecha de la carga. `fecha_modificacion` = `fecha_creacion` |

## 4. Qué va a `registro_legado`

| Motivo | Cuándo | Ejemplos |
|---|---|---|
| `SIN_CORRESPONDENCIA` | La tabla o la columna no tiene destino en v2 | `lugar_ejecucion`, `numero_constancia`, `clausulas_contractuales`, `numero_solicitud_necesidad` |
| `REGISTRO_ADICIONAL` | v1 tiene N filas donde v2 admite 1 | `contrato_suscrito` adicionales del mismo contrato (pasa la más reciente) |
| `PERDIDA_PRECISION` | El valor cambia al ajustar la escala o al pasar a entero | `valor_tasa_cambio`, `especificacion_tecnica.cantidad` con decimales |
| `EXCEDE_LONGITUD` | El texto se truncó en v2 | `observaciones` > 1000 |
| `HUERFANO` | La fila v1 no tiene padre o no se puede resolver | `contrato_estado` sin contrato, proveedor sin coincidencia en Ágora |
| `DUPLICADO` | v2 tiene una restricción única que v1 no tenía | 2.º `contrato_arrendamiento` del mismo contrato; amparo de `amparo_contrato` ya cargado desde una póliza |
| `CATALOGO_LEGADO` | Maestros de v1 que v2 referencia solo por id | `supervisor_contrato` v1, `ordenadores`, `ordenador_gasto` (el `ordenador_argo_id` quedaría sin respaldo si v1 se apaga) |

`datos_origen` guarda siempre la fila v1 completa (`row_to_json`), aunque solo se haya perdido una columna; `columnas` dice cuáles.

## 5. Nulos, duplicados y huérfanos (verificación previa, paso 1)

| Control | Acción |
|---|---|
| PK compuesta del contrato repetida tras normalizar el número | Bloquea; el analista decide cuál pasa |
| `unidad_ejecutora` o `vigencia` nulas en `contrato_general` | Bloquea (`NOT NULL` en v2) |
| `numero_contrato_suscrito` repetido en la misma vigencia | Bloquea (`uq_numero_contrato_vigencia_id_contrato_general`) |
| `(unidad_ejecutora, vigencia, numero_contrato)` repetido | Bloquea (`uq_consecutivo_elaboracion_contrato_general`) |
| Hijos sin contrato (`contrato_estado`, `contrato_disponibilidad`, `poliza`, `acta_inicio`…) | No bloquea: van a `registro_legado` (`HUERFANO`) |
| Valor v1 sin homologación | Bloquea |
| Monto con más de 13 dígitos enteros | Bloquea |
| Texto de identificación más largo que su destino | Bloquea |

## 6. Decisiones para el LT

### 6.1 `amparo_id` nulo (sin decidir)

`amparo_poliza.amparo_id` es `NOT NULL` en v2 y en v1 (`amparo_poliza.amparo`) admite nulos.

| Opción | Qué pasa | A favor | En contra |
|---|---|---|---|
| **A.** No cargar | La fila va a `registro_legado` (`HUERFANO`) y no aparece en v2 | No inventa información; v2 queda limpio | La póliza migrada queda con menos amparos de los que tenía en v1 |
| **B.** Homologar a "sin clasificar" | `homologacion` (`valor_origen = 'NULL'`, `columna_destino = 'amparo_poliza.amparo_id'`) → un parámetro "Sin clasificar" del tipo 118, que habría que crear en Parámetros CRUD | La póliza conserva todos sus amparos en v2 | Crea un parámetro que no es de negocio; las pantallas y la minuta lo mostrarían |

### 6.2 Otras
- Usuario técnico de migración para los `usuario_id NOT NULL` (§3).
- Información sin correspondencia: `jsonb` en `registro_legado` (propuesta) o tablas tipadas (`alternativa-tablas-tipadas.md`).
- Esquema `migracion` en la misma BD que `gestion_contractual` (condiciona las FK del bloque final del DDL) y tablas permanentes.

## 7. Verificación final (paso 10)

- Por cada tabla v1 de la matriz: filas v1 = filas en `correspondencia` + filas en `registro_legado` (motivos `HUERFANO`, `DUPLICADO`, `REGISTRO_ADICIONAL`) + filas excluidas por regla documentada.
- Suma de `valor_contrato` v1 = suma de `valor_pesos` v2 por vigencia (salvo huérfanos y duplicados declarados).
- Ningún `contrato_general_id` en `correspondencia` o `registro_legado` sin contrato v2.
- Exactamente una fila `actual = true` por contrato en `estado_contrato`.

## 8. Trazabilidad: consultas tipo

```sql
-- id v2 de un contrato de v1
SELECT id_destino FROM migracion.correspondencia
WHERE tabla_origen = 'argo.contrato_general' AND llave_origen = '1234|2019' AND tabla_destino = 'contrato_general';

-- todo lo migrado y conservado de un contrato v2
SELECT 'migrado' AS tipo, tabla_origen, llave_origen, tabla_destino AS detalle FROM migracion.correspondencia WHERE contrato_general_id = :id
UNION ALL
SELECT 'conservado', tabla_origen, llave_origen, motivo FROM migracion.registro_legado WHERE contrato_general_id = :id;
```

## 9. Nota para el DBA: datos personales en `registro_legado`

> [!WARNING]
> `migracion.registro_legado` guarda **filas completas de ARGO v1 de forma permanente**, y varias tienen datos personales: nombre y documento de supervisores y ordenadores, usuarios de v1, documento del proveedor y direcciones.
> Antes de crear el esquema hay que validar:
> - **Retención:** cuánto tiempo se conserva y quién autoriza depurarlo (con borrado lógico, `activo = false`, o con el procedimiento que defina el DBA).
> - **Acceso:** solo lectura para un rol de auditoría; el usuario de la aplicación (`gestion_contractual_crud`) no debería tener permisos sobre el esquema `migracion`.
> - **Marco aplicable:** política de tratamiento de datos personales de la Universidad (Ley 1581 de 2012).

## 10. Reversión

- Antes de la salida a producción, la reversión es restaurar el respaldo (P4) o recrear la BD de ensayo. No se hacen `DELETE` físicos.
- El lote se marca `REVERTIDO`. Una carga nueva crea un lote nuevo sobre una BD restaurada.

## 11. Desviaciones de los lineamientos OAS

| # | Desviación | Motivo |
|---|---|---|
| 1 | `registro_legado.datos_origen` es `jsonb` | Conserva la fila v1 completa sin inventar columnas ni depender de los tipos exactos de v1 |
| 2 | `lote_migracion.estado` y `registro_legado.motivo` son `varchar` + `CHECK`, no Parámetros CRUD | Tablas técnicas: la carga no debe depender de otro servicio |
| 3 | `correspondencia.id_destino`, `homologacion.tipo_parametro_id` y `valor_destino` sin FK física | Apuntan a varias tablas o a otros servicios (mismo criterio que `documento_contrato.entidad_id`) |
| 4 | `llave_origen` en texto | Serializa las PK compuestas de v1 |
| 5 | Restricciones únicas de varias columnas nombradas con todas sus columnas | Mismo criterio de v2 (`uq_numero_contrato_vigencia_id_contrato_general`); todas ≤ 63 caracteres |
| 6 | FK entre esquemas (`migracion` → `gestion_contractual`) en un bloque condicionado | Solo se crean si ambos esquemas están en la misma BD |

Fuera de las tablas nuevas: el modelo v2 ya usa `varchar` sin longitud en textos largos (`objeto`, `justificacion`, `descripcion`…) por decisión del LT en la #396. Esta propuesta no lo cambia.

## 12. Fuera de alcance

- Los scripts DML de carga y su ejecución (son trabajo aparte; esta issue solo define las reglas).
- Novedades (`adicion`, `suspension`, `cesion`, `cambio_supervisor`, `terminacion_anticipada`…), órdenes de compra y servicios, y necesidades (incluida `especificacion_tecnica` v1, salvo que el LT diga lo contrario).
- `contrato_cancelado`, `contrato_liquidado`, `idexud_*`, `contrato_cps`, `contrato` y `estudio_documento_pre*`, hasta que se confirme si entran.
- `documento_contrato`: v1 no tiene una tabla equivalente para los documentos del contrato.
