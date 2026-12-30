# Tipo de documento «Acta de aprobación de póliza» — Issue #447

## 1. Estado

Listo para revisión. No se ha ejecutado en ningún ambiente: lo ejecuta el líder técnico.

## 2. Propósito

`gestion_contractual.documento_contrato.tipo_documento_id` guarda el id de Parámetros del tipo de documento, del tipo 133 «Documentos Contrato» (`DOCC`, área `GC_ARGO`), como la minuta con 6805. Ese tipo solo tiene «Documentos precontractuales» (6716) y «Minuta» (6805), así que el acta de aprobación de la póliza no tiene id. Este script lo crea.

No se confunde con el tipo de documento del gestor documental: `TIPO_DOCUMENTO_ID_GESTOR_DOCUMENTAL.POLIZAS` (176, «Pólizas») sirve para subir el PDF y se mantiene. En Parámetros, el 176 es «HECTOGRAMO»: hoy está como valor provisional en el MID y en el MF y se reemplaza por el id de este script.

## 3. Valor

| Código | Nombre | Tipo | Dónde va el id |
|---|---|---|---|
| `ACTA_APROB_POL` | Acta de aprobación de póliza | `DOCC` (133 en pruebas); id 8566 en pruebas | `gestion_contractual_mid`: `POLIZA_TIPO_DOCUMENTO_ACTA_ID`. `gestion_contractual_mf`: `TIPO_DOCUMENTO_ID_PARAMETROS.ACTA_APROBACION_POLIZA`, en `src/environments/environment.ts` (producción) o `src/environments/environment.development.ts` (pruebas) |

La descripción lleva la marca `[Semilla: issue #447]`. No hay otro parámetro con el código `ACTA_APROB_POL` ni con un nombre que contenga «aprobación de póliza» (CSV de pruebas del 2026-12-30).

## 4. Scripts

Los tres scripts usan valores escritos, sin consultas para buscar ids. **El id es el de pruebas** (CSV del 2026-12-30). El insert se ejecuta una sola vez por ambiente.

| Archivo | Qué hace |
|---|---|
| `01_insert.sql` | En una transacción: crea el parámetro 8566 en el tipo 133 con todos sus valores escritos. Después deja `parametros.parametro_id_seq` en 8566 o más adelante (`setval(…, GREATEST(nextval(…), 8566))`), sin bajarla. No modifica el tipo |
| `02_rollback.sql` | Borra el id 8566 solo si está en el tipo 133 y su descripción tiene la marca `[Semilla: issue #447]`. Se cancela si otro registro lo referencia (`parametro_periodo` o `parametro_padre_id`, que son `ON DELETE SET NULL`). No baja la secuencia |
| `03_verification.sql` | Solo lectura: el id junto a la variable del MID y a la del MF, con `OK`, `NO_EXISTE` o `DISTINTO` |

**Si otro registro ya tomó ese id**, el insert falla por la llave primaria y no guarda nada. En ese caso hay que volver a generar el valor con un CSV nuevo (sección 5). Una segunda ejecución falla igual y tampoco cambia nada.

Orden de despliegue:
1. Generar el CSV del ambiente y confirmar o ajustar los valores (sección 5).
2. Ejecutar el `01_insert.sql` de `estado-poliza` y este uno detrás del otro, y luego las dos verificaciones; todas las filas deben decir `OK`.
3. Copiar el id a `POLIZA_TIPO_DOCUMENTO_ACTA_ID` del MID de ese ambiente y al environment del MF de ese ambiente: `src/environments/environment.ts` en producción, `src/environments/environment.development.ts` en pruebas.
4. Desplegar el MID y el MF.

Antes del rollback en un ambiente con actas, confirmar en la base de Gestión Contractual que ninguna fila lo usa:

```sql
SELECT COUNT(*) FROM gestion_contractual.documento_contrato
WHERE tipo_documento_id = 8566;
```

## 5. Valores por ambiente

| Valor | Pruebas | Cómo se obtiene del CSV del ambiente | Dónde aparece |
|---|---:|---|---|
| Id del tipo «Documentos Contrato» | 133 | `tipo_parametro.id` con `codigo_abreviacion = 'DOCC'` y `area_tipo_id` del área `GC_ARGO` | los tres scripts |
| Id del acta | 8566 | `MAX(parametro.id) + 8`: el siguiente a los 7 estados de `estado-poliza` | los tres scripts |
| `numero_orden` | 1 | `MAX(numero_orden) + 1` de los parámetros del tipo (en pruebas, 6716 y 6805 tienen 0) | `01_insert.sql` |

El CSV se descarga como se indica en `estado-poliza/README.md` (sección 5). En él también se confirma que no existe otro parámetro con el código `ACTA_APROB_POL` ni con el nombre «Acta de aprobación de póliza».

## 6. Pruebas

En la misma base local que `estado-poliza`, con el CSV de pruebas del 2026-12-30 (ver su sección 6):

| Caso | Resultado |
|---|---|
| Insert | 1 parámetro en el tipo 133; secuencia en 8566 |
| Verificación | `OK` para la variable del MID y la del MF, con el mismo id |
| Segunda ejecución seguida | Falla por la llave primaria; sin cambios |
| Parámetro nuevo sin id después del insert | Toma 8567; no choca |
| Rollback y segunda ejecución | Borra el valor; la segunda borra 0. Datos iguales a los del CSV |
| Insert otra vez | `OK`; con la secuencia ya por delante no la baja |
| Id 8566 ocupado por otro registro | El insert falla sin cambios; el rollback no borra el registro ajeno |
