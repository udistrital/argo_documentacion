# Estados de la póliza (`EST_POLIZA`) — Issue #447

## 1. Estado

Listos para revisión. No se han ejecutado en ningún ambiente: los ejecuta el líder técnico.

## 2. Propósito

Estados del acta de aprobación de la póliza (Rectoría), en el área `GC_ARGO` de Parámetros (id 25 en pruebas; los scripts la buscan por código). Los guarda `gestion_contractual.estado_poliza.estado_parametro_id` (sin llave foránea; otra base) y los usa `gestion_contractual_mid` por id, con una variable de entorno por estado. El MID no lee el código de Parámetros: lo asocia por id a su propio código interno.

Máquina de estados vigente: [comentario de la #447](https://github.com/udistrital/argo_documentacion/issues/447).

## 3. Valores

Tipo: `EST_POLIZA` «Estados de la póliza». Las descripciones del tipo y de los valores llevan la marca `[Semilla: issue #447]`.

| Orden | Código en Parámetros | Nombre | Variable de `gestion_contractual_mid` |
|---:|---|---|---|
| 1 | `POR_REGISTRAR_ACTA` | Por registrar acta | `POLIZA_ESTADO_POR_REGISTRAR_ACTA_ID` |
| 2 | `ACTA_REGISTRADA` | Acta registrada | `POLIZA_ESTADO_ACTA_REGISTRADA_ID` |
| 3 | `EN_REVISION_JEFE` | En revisión del jefe | `POLIZA_ESTADO_EN_REVISION_JEFE_ID` |
| 4 | `ACTA_APROBADA_JEFE` | Aprobada por el jefe | `POLIZA_ESTADO_ACTA_APROBADA_JEFE_ID` |
| 5 | `EN_REVISION_SUPERV` | En revisión del supervisor | `POLIZA_ESTADO_EN_REVISION_SUPERVISOR_ID` |
| 6 | `ACTA_APROBADA_SUPERV` | Aprobada por el supervisor | `POLIZA_ESTADO_ACTA_APROBADA_SUPERVISOR_ID` |
| 7 | `RECHAZADA` | Rechazada | `POLIZA_ESTADO_RECHAZADA_ID` |

- **Códigos 5 y 6 abreviados:** `codigo_abreviacion` es `varchar(20)` (DDL de `parametros_crud` y pruebas: ningún código de los 6.784 parámetros pasa de 20). `EN_REVISION_SUPERVISOR` (22) y `ACTA_APROBADA_SUPERVISOR` (24) no caben. Como el MID usa el id, el código de Parámetros es solo una etiqueta.
- **Descripción:** en el DDL es `varchar(100)`; todas, con la marca, miden como máximo 92.
- **Choques revisados** (GET de solo lectura a Parámetros de pruebas, 2026-12-24 y 2026-12-29): no existen el tipo `EST_POLIZA` ni «Estados de la póliza», ni parámetros con los códigos de esta tabla salvo `RECHAZADA`. El código `RECHAZADA` ya existe en el tipo 176 (otra área, «Solicitud rechazada por la empresa»); no choca porque los scripts identifican cada valor dentro de su tipo.

## 4. Scripts

| Archivo | Qué hace |
|---|---|
| `01_insert.sql` | Exige el área `GC_ARGO`. Crea el tipo y los valores que no existan, sin fijar ids, en el orden de la tabla. Se cancela si hay un tipo con el mismo nombre y otro código (o al revés) o duplicados. Una segunda ejecución no cambia nada |
| `02_rollback.sql` | Elimina solo los valores y el tipo con la marca `[Semilla: issue #447]`. Se cancela si hay duplicados, identidad distinta o dependencias en `parametros` (hijos o `parametro_periodo`). Conserva los valores sin marca y, con ellos, el tipo |
| `03_verification.sql` | Solo lectura: área y tipo, **cada variable `POLIZA_ESTADO_*_ID` con su id**, valores adicionales, duplicados y procedencia |

Orden de despliegue:
1. Ejecutar `01_insert.sql` y luego `03_verification.sql`; todas las filas deben decir `OK`.
2. Copiar cada `parametro_id` de la sección 2 a su variable en la configuración de `gestion_contractual_mid` del ambiente.
3. Desplegar el MID y el MF.

Para cambiar la lista, ajustar a la vez el bloque `VALUES` de `01_insert.sql`, las dos listas de `02_rollback.sql` y las secciones 2 y 3 de `03_verification.sql`.

Antes del rollback en un ambiente con pólizas, confirmar en la base de Gestión Contractual que ninguna fila los usa:

```sql
SELECT COUNT(*) FROM gestion_contractual.estado_poliza
WHERE estado_parametro_id IN (/* ids de la verificación */);
```

## 5. Pruebas

En PostgreSQL 14 local con el DDL de `parametros_crud` (`database/scripts/20211220_191816_initial_from_sql.up.sql`) y una semilla como pruebas (área 25 `GC_ARGO`, tipo 133 con 6716 y 6805, tipo 176 con `RECHAZADA`), 2026-12-24:

| Caso | Resultado |
|---|---|
| Primera ejecución | Crea 1 tipo y 7 valores, con ids en orden |
| Segunda ejecución | Sin cambios |
| Verificación | `OK` en el tipo y las 7 variables; 0 adicionales y 0 duplicados; procedencia con la marca |
| Rollback | Borra los 7 valores y el tipo. Una segunda ejecución avisa que no hay nada que revertir. El `RECHAZADA` del tipo 176 no cambia |
| Cargue después del rollback | Vuelve a crear el tipo y los valores, con `OK` |
| Rollback con un parámetro hijo | Se cancela sin borrar nada |
| Tipo con el mismo nombre y otro código | El cargue se cancela por conflicto de identidad |
| Sin área `GC_ARGO` | El cargue se cancela |
| Valor sin marca en el tipo | El rollback lo conserva y conserva el tipo |
| Códigos de 22 y 24 caracteres | `value too long for type character varying(20)` |
