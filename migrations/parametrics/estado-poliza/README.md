# Estados de la póliza (`EST_POLIZA`) — Issue #447

## 1. Estado

Listos para revisión. No se han ejecutado en ningún ambiente: los ejecuta el líder técnico.

## 2. Propósito

Estados del acta de aprobación de la póliza (Rectoría), en el área `GC_ARGO` de Parámetros (id 25 en pruebas). Los guarda `gestion_contractual.estado_poliza.estado_parametro_id` (sin llave foránea; otra base) y los usa `gestion_contractual_mid` por id, con una variable de entorno por estado. El MID no lee el código de Parámetros: lo asocia por id a su propio código interno.

Máquina de estados vigente: [comentario de la #447](https://github.com/udistrital/argo_documentacion/issues/447).

## 3. Valores

Tipo: `EST_POLIZA` «Estados de la póliza» (id 253 en pruebas, área 25). Las descripciones del tipo y de los valores llevan la marca `[Semilla: issue #447]`.

| Orden | Id en pruebas | Código en Parámetros | Nombre | Variable de `gestion_contractual_mid` |
|---:|---:|---|---|---|
| 1 | 8559 | `POR_REGISTRAR_ACTA` | Por registrar acta | `POLIZA_ESTADO_POR_REGISTRAR_ACTA_ID` |
| 2 | 8560 | `ACTA_REGISTRADA` | Acta registrada | `POLIZA_ESTADO_ACTA_REGISTRADA_ID` |
| 3 | 8561 | `EN_REVISION_JEFE` | En revisión del jefe | `POLIZA_ESTADO_EN_REVISION_JEFE_ID` |
| 4 | 8562 | `ACTA_APROBADA_JEFE` | Aprobada por el jefe | `POLIZA_ESTADO_ACTA_APROBADA_JEFE_ID` |
| 5 | 8563 | `EN_REVISION_SUPERV` | En revisión del supervisor | `POLIZA_ESTADO_EN_REVISION_SUPERVISOR_ID` |
| 6 | 8564 | `ACTA_APROBADA_SUPERV` | Aprobada por el supervisor | `POLIZA_ESTADO_ACTA_APROBADA_SUPERVISOR_ID` |
| 7 | 8565 | `RECHAZADA` | Rechazada | `POLIZA_ESTADO_RECHAZADA_ID` |

- **Códigos 5 y 6 abreviados:** `codigo_abreviacion` es `varchar(20)` (DDL de `parametros_crud` y pruebas: ningún código de los 6.790 parámetros pasa de 20). `EN_REVISION_SUPERVISOR` (22) y `ACTA_APROBADA_SUPERVISOR` (24) no caben. Como el MID usa el id, el código de Parámetros es solo una etiqueta.
- **Descripción:** en el DDL es `varchar(100)`; todas, con la marca, miden como máximo 92.
- **Choques revisados** (CSV de pruebas del 2026-12-30): no existen el tipo `EST_POLIZA` ni «Estados de la póliza», ni parámetros con los códigos de esta tabla salvo `RECHAZADA` (7210, tipo 176, otra área). No choca porque es otro tipo y los scripts trabajan por id.

## 4. Scripts

Los tres scripts usan valores escritos, sin consultas para buscar ids. **Los ids son los de pruebas** (CSV del 2026-12-30). El insert se ejecuta una sola vez por ambiente.

| Archivo | Qué hace |
|---|---|
| `01_insert.sql` | En una transacción: crea el tipo 253 y los 7 estados 8559–8565 con todos sus valores escritos. Después deja `parametros.tipo_parametro_id_seq` y `parametros.parametro_id_seq` en el último id escrito o más adelante (`setval(…, GREATEST(nextval(…), id))`), sin bajarlas |
| `02_rollback.sql` | Borra los ids 8559–8565 y el tipo 253, solo si su descripción tiene la marca `[Semilla: issue #447]`. Se cancela si otro registro los referencia (`parametro_periodo` o `parametro_padre_id`, que son `ON DELETE SET NULL`). No baja las secuencias |
| `03_verification.sql` | Solo lectura: cada id con la variable donde va y `OK`, `NO_EXISTE` o `DISTINTO` |

**Si otro registro ya tomó uno de esos ids**, el insert falla por la llave primaria y no guarda nada (ni el tipo ni los demás estados). En ese caso hay que volver a generar los valores con un CSV nuevo (sección 5). Una segunda ejecución falla igual y tampoco cambia nada.

Orden de despliegue:
1. Generar el CSV del ambiente y confirmar o ajustar los valores (sección 5).
2. Ejecutar este `01_insert.sql` y el de `tipo-documento-acta-poliza` uno detrás del otro, y luego las dos verificaciones; todas las filas deben decir `OK`.
3. Copiar cada id a su variable en `gestion_contractual_mid` del ambiente.
4. Desplegar el MID y el MF.

Antes del rollback en un ambiente con pólizas, confirmar en la base de Gestión Contractual que ninguna fila los usa:

```sql
SELECT COUNT(*) FROM gestion_contractual.estado_poliza
WHERE estado_parametro_id BETWEEN 8559 AND 8565;
```

## 5. Valores por ambiente

| Valor | Pruebas | Cómo se obtiene del CSV del ambiente | Dónde aparece |
|---|---:|---|---|
| Id del área `GC_ARGO` | 25 | `area_tipo.id` con `codigo_abreviacion = 'GC_ARGO'` | `01_insert.sql` (`area_tipo_id`), `02_rollback.sql`, `03_verification.sql` |
| Id del tipo `EST_POLIZA` | 253 | `MAX(tipo_parametro.id) + 1` | los tres scripts |
| `numero_orden` del tipo | 1 | `MAX(numero_orden) + 1` de los tipos con ese `area_tipo_id` (en pruebas todos tienen 0) | `01_insert.sql` |
| Ids de los 7 estados | 8559–8565 | `MAX(parametro.id) + 1` a `+ 7`, en el orden de la tabla de la sección 3 | los tres scripts |

El id del acta (`tipo-documento-acta-poliza`) es el siguiente a los estados (`MAX(parametro.id) + 8`; 8566 en pruebas), así que los dos scripts no se cruzan.

**CSV del ambiente** (solo lectura). Por la API, con todos los registros, activos e inactivos:

```sh
curl -s "$PARAMETROS_CRUD/area_tipo?limit=0&sortby=id&order=asc"
curl -s "$PARAMETROS_CRUD/tipo_parametro?limit=0&sortby=id&order=asc"
curl -s "$PARAMETROS_CRUD/parametro?limit=0&sortby=id&order=asc"
```

O desde la base:

```sql
\copy (SELECT * FROM parametros.area_tipo ORDER BY id) TO 'area_tipo.csv' CSV HEADER
\copy (SELECT * FROM parametros.tipo_parametro ORDER BY id) TO 'tipo_parametro.csv' CSV HEADER
\copy (SELECT * FROM parametros.parametro ORDER BY id) TO 'parametro.csv' CSV HEADER
```

En el CSV también se confirma que no existen el tipo `EST_POLIZA` ni sus códigos dentro de él. El valor actual de las secuencias no aparece en el CSV; por eso el insert no las baja si ya van más adelante.

## 6. Pruebas

PostgreSQL 14 local con el DDL de `parametros_crud` (`database/scripts/20211220_191816_initial_from_sql.up.sql`) y el CSV de pruebas del 2026-12-30 (36 áreas, 213 tipos, 6.790 parámetros, 602 inactivos; secuencias en 252 y 8558). En pruebas `parametro.nombre` y `parametro.descripcion` admiten 150 caracteres (el DDL dice 100); se ampliaron en local para cargar el CSV. Las descripciones de estos scripts miden como máximo 92.

| Caso | Resultado |
|---|---|
| Insert de los dos scripts | 1 tipo y 8 parámetros; secuencias en 253 y 8566 |
| Verificación | 8 de 8 y 2 de 2 en `OK` |
| Segunda ejecución seguida | Falla por la llave primaria; tablas y secuencias sin cambios, también sin `ON_ERROR_STOP` (el resto de la transacción se ignora y termina en `ROLLBACK`) |
| Tipo y parámetro nuevos sin id después del insert | Toman 254 y 8567; no chocan |
| Rollback | Borra los 8 parámetros y el tipo; los datos quedan iguales a los del CSV (mismo md5). Una segunda ejecución borra 0 |
| Verificación tras el rollback | `NO_EXISTE` en todas las filas |
| Insert otra vez | 8 de 8 y 2 de 2 en `OK`. Con las secuencias ya por delante (254 y 8568) no las baja |
| Rollback con un parámetro hijo de 8560 | Se cancela sin borrar nada |
| Id 8563 ocupado por otro registro | El insert falla; no se crea el tipo ni ningún estado; secuencias sin cambios |
| Id 8566 ocupado (acta) | El insert del acta falla sin cambios |
| Rollback con los ids ocupados por registros sin marca | Borra 0; los registros ajenos se conservan |
