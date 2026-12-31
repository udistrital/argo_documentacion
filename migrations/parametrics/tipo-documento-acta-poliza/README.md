# Tipo de documento «Acta de aprobación de póliza» — Issue #447

## 1. Estado

Listo para revisión. No se ha ejecutado en ningún ambiente: lo ejecuta el líder técnico.

## 2. Propósito

`gestion_contractual.documento_contrato.tipo_documento_id` guarda el id de Parámetros del tipo de documento, del tipo «Documentos Contrato» (`DOCC`, área `GC_ARGO`; 133 en pruebas), como la minuta con 6805. Ese tipo solo tiene «Documentos precontractuales» (6716) y «Minuta» (6805), así que el acta de aprobación de la póliza no tiene id. Este script lo crea.

No se confunde con el tipo de documento del gestor documental: `TIPO_DOCUMENTO_ID_GESTOR_DOCUMENTAL.POLIZAS` (176, «Pólizas») sirve para subir el PDF y se mantiene. En Parámetros, el 176 es «HECTOGRAMO» y no se usa.

## 3. Valor

| Código | Nombre | Orden | Tipo | Dónde va el id |
|---|---|---:|---|---|
| `ACTA_APROB_POL` | Acta de aprobación de póliza | 1 | `DOCC` (133 en pruebas) | `gestion_contractual_mid`: `POLIZA_TIPO_DOCUMENTO_ACTA_ID`. `gestion_contractual_mf`: `TIPO_DOCUMENTO_ID_PARAMETROS.ACTA_APROBACION_POLIZA`, en `src/environments/environment.ts` (producción) o `src/environments/environment.development.ts` (pruebas) |

La descripción lleva la marca `[Semilla: issue #447]`. El id lo asigna la base. No hay otro parámetro con el código `ACTA_APROB_POL` ni con un nombre que contenga «aprobación de póliza» (CSV y GET de pruebas del 2026-12-30).

## 4. Scripts

| Archivo | Qué hace |
|---|---|
| `01_insert.sql` | En una transacción, con `INSERT … VALUES` y sin la columna `id`: crea el parámetro en el tipo 133. No consulta tablas ni modifica el tipo |
| `02_rollback.sql` | Busca el parámetro por código `ACTA_APROB_POL`, tipo 133 y la marca, y lo borra. Conserva los registros sin la marca. Se cancela si otro registro lo referencia (`parametro_periodo` o `parametro_padre_id`, que son `ON DELETE SET NULL`) |
| `03_verification.sql` | Solo lectura, con la misma búsqueda: el id asignado junto a la variable del MID y a la del MF, con `OK`, `NO_EXISTE`, `DISTINTO` o `DUPLICADO` |

**Se ejecuta una sola vez por ambiente.** El DDL de `parametros_crud` no tiene restricción única por código, así que una segunda ejecución crea otro `ACTA_APROB_POL` y la verificación lo muestra como `DUPLICADO`. Si pasa, `02_rollback.sql` borra las copias y se vuelve a ejecutar el insert una vez.

Orden:
1. Ejecutar el `01_insert.sql` de `estado-poliza` y este, y luego las dos verificaciones. Todas las filas deben decir `OK`.
2. Copiar el `id_asignado` a `POLIZA_TIPO_DOCUMENTO_ACTA_ID` del MID de ese ambiente y al environment del MF de ese ambiente: `src/environments/environment.ts` en producción, `src/environments/environment.development.ts` en pruebas.
3. Desplegar el MID y el MF.

Antes del rollback en un ambiente con actas, confirmar en la base de Gestión Contractual que ninguna fila usa el id que mostró la verificación:

```sql
SELECT COUNT(*) FROM gestion_contractual.documento_contrato
WHERE tipo_documento_id = <id de la verificación>;
```

## 5. Valores por ambiente

Para producción solo cambia el **id del tipo «Documentos Contrato»** (133 en pruebas). Aparece en los tres scripts (`tipo_parametro_id = 133`). Se obtiene con:

```sql
SELECT t.id
FROM parametros.tipo_parametro t
JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
WHERE t.codigo_abreviacion = 'DOCC' AND a.codigo_abreviacion = 'GC_ARGO';
```

El código, el nombre, el orden y la descripción son iguales en todos los ambientes. El id del área está en `estado-poliza/README.md`.

## 6. Pruebas

En la misma base local que `estado-poliza`, con el CSV de pruebas del 2026-12-30 (ver su sección 6):

| Caso | Resultado |
|---|---|
| Insert después de los estados | Toma 8565; verificación 2 de 2 en `OK` |
| Rollback | Borra 1; datos iguales a los del CSV. Una segunda ejecución borra 0 |
| Insert otra vez y con la secuencia más adelante (9500) | Toma el siguiente id (8572 y 9507); `OK` |
| Segunda ejecución seguida | Otra copia; `DUPLICADO`; el rollback borra las dos |
| Rollback con un `ACTA_APROB_POL` sin la marca en el tipo 133 | Borra solo el de la marca; el otro se conserva |
