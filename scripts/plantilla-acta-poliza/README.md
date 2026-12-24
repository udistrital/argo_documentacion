# Versión nueva de la plantilla del acta de aprobación de póliza — Issue #431

**Objeto.** Crear en el serverless de plantillas (`plantillas_crud`) la versión 2 de la plantilla PAAP del acta de aprobación de póliza (GC-PR-013-FR-044 v02), que usa `minuta_contractual_mid`. Sirve para pruebas y para el paso a producción.

**Issue:** [udistrital/argo_documentacion#431](https://github.com/udistrital/argo_documentacion/issues/431)

| Archivo | Contenido |
|---|---|
| `crear-version.sh` | Crea la versión nueva con `curl` e imprime el id que debe ir en el MID. |
| `plantilla-paap-v2.json` | Cuerpo del `POST /plantilla`: la plantilla corregida (con los logos) y sus datos de versión. |
| `.env.example` | Variable de la URL del serverless. |

## Cómo se versiona

Una versión nueva es otro documento: `POST /plantilla` con el mismo `grupo_id` (`933af075-3c3e-4c68-b4d5-09cbf8d61717`) y `version` + 1. El serverless le asigna un `_id` nuevo y **no desactiva** la versión anterior, que sigue disponible con su `_id`. El MID usa la versión que indique su variable `PLANTILLA_ACTA_POLIZA_ID`.

## Uso

Requiere bash, `curl` y `python3`. La URL del serverless no va en el repositorio: se pasa por variable o parámetro.

```bash
cd scripts/plantilla-acta-poliza
PLANTILLAS_CRUD_URL=<url del serverless del ambiente> ./crear-version.sh
# o bien
./crear-version.sh <url del serverless del ambiente>
```

El script:

1. Valida el JSON y le pone la fecha de creación del día.
2. Revisa que esa versión no exista ya en el grupo; si existe, no crea otra y muestra su `_id`.
3. Crea la versión con `POST /plantilla`. Si la respuesta no es `201` con `Success: true`, termina con error y muestra el mensaje del serverless.
4. Lee la plantilla creada con `GET /plantilla/{_id}` y comprueba que el contenido quedó completo.
5. Imprime `PLANTILLA_ACTA_POLIZA_ID=<_id>`.

## Después de crearla

1. Poner el `_id` impreso en la variable `PLANTILLA_ACTA_POLIZA_ID` de `minuta_contractual_mid` en ese ambiente y reiniciar el servicio.
2. Verificar:
   - `GET <url>/plantilla/<_id>` responde la plantilla con `version: 2` y `codigo_abreviacion: PAAP`.
   - `GET <url>/plantilla?query=grupo_id:933af075-3c3e-4c68-b4d5-09cbf8d61717&fields=_id,version,activo` lista las dos versiones.
   - En el MF, al abrir el acta de una póliza registrada, el PDF sale con el formato del FR-044.

La versión 1 queda como respaldo: para volver a ella basta con poner su `_id` en la variable.
