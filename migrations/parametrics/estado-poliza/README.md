# Estados de la póliza (`EST_POLIZA`) — Issue #447

## 1. Estado

Listos para revisión. No se han ejecutado en ningún ambiente: los ejecuta el líder técnico.

## 2. Propósito

Estados del acta de aprobación de la póliza (Rectoría), en el área `GC_ARGO` de Parámetros. Los guarda `gestion_contractual.estado_poliza.estado_parametro_id` (sin llave foránea; otra base) y los usa `gestion_contractual_mid` por id, con una variable de entorno por estado. El MID no lee el código de Parámetros: lo asocia por id a su propio código interno.

Máquina de estados vigente: [comentario de la #447](https://github.com/udistrital/argo_documentacion/issues/447#issuecomment-8047950311).

## 3. Valores

Tipo: `EST_POLIZA` «Estados de la póliza», en el área `GC_ARGO` (25 en pruebas), con `numero_orden` 1. Las descripciones del tipo y de los valores llevan la marca `[Semilla: issue #447]`. Los ids los asigna la base.

| Orden | Código en Parámetros | Nombre | Variable de `gestion_contractual_mid` |
|---:|---|---|---|
| 1 | `POR_REGISTRAR_ACTA` | Por registrar acta | `POLIZA_ESTADO_POR_REGISTRAR_ACTA_ID` |
| 2 | `ACTA_REGISTRADA` | Acta registrada | `POLIZA_ESTADO_ACTA_REGISTRADA_ID` |
| 3 | `EN_REVISION_JEFE` | En revisión del jefe | `POLIZA_ESTADO_EN_REVISION_JEFE_ID` |
| 4 | `ACTA_APROBADA_JEFE` | Aprobada por el jefe | `POLIZA_ESTADO_ACTA_APROBADA_JEFE_ID` |
| 5 | `EN_REVISION_SUPERV` | En revisión del supervisor | `POLIZA_ESTADO_EN_REVISION_SUPERVISOR_ID` |
| 6 | `RECHAZADA` | Rechazada | `POLIZA_ESTADO_RECHAZADA_ID` |

- **Código 5 abreviado:** `codigo_abreviacion` es `varchar(20)` y `EN_REVISION_SUPERVISOR` tiene 22 caracteres. Como el MID usa el id, el código de Parámetros es solo una etiqueta.
- **Choques revisados** (CSV y GET de pruebas del 2026-12-30): no existen el tipo `EST_POLIZA` ni «Estados de la póliza», ni parámetros con estos códigos, salvo `RECHAZADA` (tipo 176, otra área). No choca porque es otro tipo.

## 4. Scripts

| Archivo | Qué hace |
|---|---|
| `01_insert.sql` | En una transacción, con `INSERT … VALUES` y sin la columna `id`: crea el tipo en el área 25 y los 6 estados. Los estados se enlazan al tipo con `currval('parametros.tipo_parametro_id_seq')`, el id que la secuencia acaba de asignar al tipo en esa misma sesión. No consulta tablas ni mueve secuencias |
| `02_rollback.sql` | Busca el tipo por código `EST_POLIZA`, área 25 y la marca, y sus estados por código y marca, y los borra. Se cancela si el tipo tiene otros parámetros o si otro registro referencia los estados (`parametro_periodo` o `parametro_padre_id`, que son `ON DELETE SET NULL`) |
| `03_verification.sql` | Solo lectura, con la misma búsqueda: el id asignado a cada estado junto a la variable donde va, con `OK`, `NO_EXISTE`, `DISTINTO` o `DUPLICADO` |

**Se ejecuta una sola vez por ambiente.** Las tablas de Parámetros solo tienen llave primaria y llaves foráneas: el DDL de `parametros_crud` no tiene restricción única por código. En pruebas ya hay códigos repetidos dentro de un mismo tipo. Una segunda ejecución crea otro tipo `EST_POLIZA` con otros 6 estados, y la verificación lo muestra como `DUPLICADO`. Si pasa, `02_rollback.sql` borra todas las copias y se vuelve a ejecutar el insert una vez.

Orden:
1. Ejecutar este `01_insert.sql` y el de `tipo-documento-acta-poliza`, y luego las dos verificaciones. Todas las filas deben decir `OK`.
2. Copiar cada `id_asignado` a su variable en `gestion_contractual_mid` del ambiente.
3. Desplegar el MID y el MF.

Antes del rollback en un ambiente con pólizas, confirmar en la base de Gestión Contractual que ninguna fila usa los ids que mostró la verificación:

```sql
SELECT COUNT(*) FROM gestion_contractual.estado_poliza
WHERE estado_parametro_id IN (<ids de la verificación>);
```

## 5. Valores por ambiente

Para producción solo cambia el **id del área `GC_ARGO`** (25 en pruebas). Aparece en los tres scripts (`area_tipo_id = 25`). Se obtiene con:

```sql
SELECT id FROM parametros.area_tipo WHERE codigo_abreviacion = 'GC_ARGO';
```

Los códigos, nombres, orden y descripciones son iguales en todos los ambientes. El id del tipo de documento del acta (133 en pruebas) está en `tipo-documento-acta-poliza/README.md`.

## 6. Pruebas

PostgreSQL 14 local con el DDL de `parametros_crud` (`database/scripts/20211220_191816_initial_from_sql.up.sql`) y el CSV de pruebas del 2026-12-30: 36 áreas, 213 tipos y 6.790 parámetros, con las secuencias en 252 y 8558. En pruebas, `parametro.nombre` y `parametro.descripcion` admiten 150 caracteres (el DDL dice 100); se ampliaron en local para cargar el CSV. Las descripciones de estos scripts miden como máximo 92.

| Caso | Resultado |
|---|---|
| Insert de los dos scripts | El tipo toma 253, los estados 8559–8564 y el acta 8565. Verificación 7 de 7 y 2 de 2 en `OK` |
| Rollback | Borra 1 tipo, 6 estados y el acta. Los datos quedan iguales a los del CSV (mismo md5). Una segunda ejecución borra 0 |
| Verificación tras el rollback | `NO_EXISTE` en todas las filas |
| Insert otra vez | Toma los siguientes ids (254, 8566–8572), todo en `OK` |
| Segunda ejecución seguida | Crea otra copia; la verificación muestra `DUPLICADO` en todas las filas; el rollback borra las dos copias |
| Secuencias más adelante que el último id (400 y 9500) | Toma 401 y 9501–9507, todo en `OK` |
| Otra sesión inserta un tipo entre el tipo y los estados | Los estados quedan en el tipo de esta sesión; el de la otra no recibe ninguno |
| Rollback con un parámetro hijo de un estado | Se cancela sin borrar nada |
| Rollback con un parámetro ajeno en el tipo `EST_POLIZA` | Se cancela sin borrar nada |
