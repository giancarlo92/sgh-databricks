# Bronze

Ocho jobs copian cada lote, sin cambiarlo, a tablas Delta de solo anexado. La explicación completa está en [Bronze](../../../docs/02-bronze.md).

## Carpetas

| Carpeta | Contenido |
| --- | --- |
| `<módulo>/resources/` | El volumen `ingesta` y el job del módulo |
| `<módulo>/sql/` | Un lector por tabla: qué columnas tiene y cómo se leen los JSONL |
| [`_shared/notebooks/lote.py`](_shared/notebooks/lote.py) | El notebook de todos los jobs: pedir, cargar y confirmar |
| [`_shared/sql/`](_shared/sql) | Consultas comunes |

| Módulo | Clave del job | Tablas |
| --- | --- | ---: |
| `configuracion` | `cargar_configuracion` | 14 |
| `personal` | `cargar_personal` | 5 |
| `admision` | `cargar_admision` | 13 |
| `agendamiento_medico` | `cargar_agenda` | 6 |
| `atenciones` | `cargar_atenciones` | 19 |
| `centro_quirurgico` | `cargar_cirugia` | 19 |
| `economia` | `cargar_economia` | 15 |
| `farmacia` | `cargar_farmacia` | 19 |

Los lectores de `sql/` salen de [`generar_extraccion.py`](../../../datagen/conector/_tools/generar_extraccion.py). No se editan a mano.

## Tareas de cada job

| Tarea | Qué hace |
| --- | --- |
| `solicitar_lotes` | Pide el lote. Con `fuente: sintetica`, inventa los datos ahí mismo |
| `cargar_bronce` | Anexa cada tabla y comprueba filas, claves y columnas |
| `confirmar_lotes` | Vuelve a comprobar y deja la confirmación |

Python es necesario porque escribe y espera archivos en el volumen. Cada escritura lleva un identificador por lote, así que un reintento no duplica filas. [Escrituras idempotentes](https://docs.delta.io/delta-batch/#idempotent-writes)

## Ejecutar un módulo

Desde la raíz, un módulo a la vez:

```powershell
databricks bundle run cargar_atenciones -p <perfil>
```

## Recuperar la historia

Si las tablas se pierden pero el volumen sigue, se reconstruyen sin pedir datos nuevos. En Databricks abre el job, entra a la tarea `cargar_bronce`, copia sus parámetros y ejecuta el notebook con `modo=historico` y `run_id` vacío. Recorre todos los lotes confirmados.

Los eventos no pasan por aquí: tienen su [propio pipeline](../eventos/README.md).
