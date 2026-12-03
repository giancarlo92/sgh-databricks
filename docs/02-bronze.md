# 02 · Bronze

Bronze guarda cada lote **tal como llegó**. No corrige, no borra y no cambia tipos: todo es texto. Si una regla de Silver cambia, los datos originales siguen aquí.

## Tablas por módulo

| Esquema | Job | Clave en la CLI | Tablas |
| --- | --- | --- | ---: |
| `configuracion` | SGH - Ingesta bronze.configuracion | `cargar_configuracion` | 14 |
| `personal` | SGH - Ingesta bronze.personal | `cargar_personal` | 5 |
| `admision` | SGH - Ingesta bronze.admision | `cargar_admision` | 13 |
| `agendamiento_medico` | SGH - Ingesta bronze.agendamiento_medico | `cargar_agenda` | 6 |
| `atenciones` | SGH - Ingesta bronze.atenciones | `cargar_atenciones` | 19 |
| `centro_quirurgico` | SGH - Ingesta bronze.centro_quirurgico | `cargar_cirugia` | 19 |
| `economia` | SGH - Ingesta bronze.economia | `cargar_economia` | 15 |
| `farmacia` | SGH - Ingesta bronze.farmacia | `cargar_farmacia` | 19 |

Son 110 tablas y 962 columnas. Conservan el nombre de origen, por ejemplo `bronze.agendamiento_medico.appointments`. `bronze.eventos.mensajes` es aparte: la llena el [pipeline de eventos](../lakehouse/transformations/eventos/README.md).

## Contratos

Un contrato por módulo, en [`datagen/conector/contracts`](../datagen/conector/contracts), dice qué tablas y columnas se esperan, la clave de cada tabla y su modo.

| Modo | Tablas | Qué llega en cada lote |
| --- | ---: | --- |
| `full` | 78 | La tabla completa. Para catálogos y tablas pequeñas |
| `delta` | 32 | Solo altas, cambios y bajas frente al último lote confirmado |

El modo `delta` **no depende de una columna de fecha**. La fuente entrega todas las filas, el conector calcula la huella de cada una y compara. Así también detecta filas borradas.

Las tablas `delta`:

| Módulo | Tablas |
| --- | --- |
| Admisión | `affiliations` |
| Agendamiento médico | `appointments`, `appointment_reschedules`, `physician_schedule_blocks` |
| Economía | Caja, ingresos y egresos, cuotas, comprobantes con su detalle y sus pagos, y notas de crédito (8) |
| Atenciones | Atención, encuentro, anamnesis, examen, refracción, triaje, orden y receta (8) |
| Centro quirúrgico | Programación, parte y suspensión (3) |
| Farmacia | Contratos de montura, preventas, ventas, movimientos y existencias, con sus detalles (9) |
| Personal y configuración | Ninguna |

## El ciclo de un lote

Cada job tiene tres tareas y usa el mismo [notebook](../lakehouse/transformations/bronze/_shared/notebooks/lote.py).

```mermaid
sequenceDiagram
  participant J as Job de ingesta
  participant V as Volumen ingesta
  participant F as Fuente
  participant B as Tablas Bronze
  J->>V: solicitar_lotes: deja el pedido
  F->>V: JSONL por tabla, huellas y recibo
  J->>B: cargar_bronce: anexa cada tabla
  J->>B: comprueba filas, claves y columnas
  J->>V: confirmar_lotes: deja la confirmación
```

| Archivo en el volumen | Qué es |
| --- | --- |
| `<tabla>/<run_id>.jsonl` | Las filas del lote |
| `docker/requests` | Pedidos |
| `docker/results` | Recibos: filas y huella de cada archivo |
| `docker/fingerprints` | Huellas SHA-256 de cada fila |
| `docker/commits` | Confirmaciones |

En Agendamiento médico, la carpeta de control es `docker/agendamiento_medico/`.

## Garantías

| Garantía | Cómo |
| --- | --- |
| No se duplica un lote | Cada escritura lleva `txnAppId` con catálogo, esquema, tabla y lote. Delta ignora un reintento |
| No se pierde una fila | Se cotejan las filas de la tabla con las del recibo |
| No hay claves repetidas en un lote | Se comprueba la clave de cada tabla |
| No hay columnas fuera de contrato | `_rescued_data` debe venir vacío |
| No se salta un lote | Cada lote `delta` apunta a su lote base |
| No se altera lo guardado | Las tablas tienen `delta.appendOnly = true` |

Un lote sin confirmar no cuenta: el siguiente se compara con el último confirmado.

Columnas técnicas de cada tabla: `ingest_run_id`, `_source_file`, `_ingested_at` y `_rescued_data`.

## Fuente 1: datos inventados

Es la que despliega el [`databricks.yml`](../databricks.yml) de la raíz. Cada job recibe `fuente: sintetica`, y la tarea `solicitar_lotes` inventa las filas con SQL y arma el lote ahí mismo. [Especificación](specs/datos-inventados.md)

- El inicio se fija en la primera carga, según `meses`, y se guarda en el volumen de configuración, en `docker/sintetica.json`.
- Cada módulo recuerda su último `corte`. Un corte nuevo no puede ser anterior.
- Si el volumen ya tiene lotes de otra fuente, se detiene sin escribir.

## Fuente 2: base PostgreSQL (opcional)

Para quien tenga una base con las tablas de SGH. El [conector](../datagen/conector/worker.py) corre en Docker, fuera de Databricks:

1. Cada 4 segundos busca pedidos nuevos en los ocho volúmenes.
2. Si hay uno, lee la base con el SQL de [`postgres/`](../datagen/conector/postgres), en una transacción de solo lectura.
3. Publica el lote y el recibo en el volumen.

La dirección de la base va en la variable `SGH_SOURCE_URL`, con un usuario de solo lectura. Con esta fuente el contenedor debe estar en marcha durante la carga. Su identidad solo necesita:

| Objeto | Permiso |
| --- | --- |
| Catálogo `bronze` | `USE CATALOG` |
| Los 8 esquemas de ingesta | `USE SCHEMA` |
| El volumen `ingesta` de cada esquema | `READ VOLUME` y `WRITE VOLUME` |

No necesita permisos sobre las tablas ni sobre Silver o Gold. El `databricks.yml` de la raíz no despliega este conector.

## Recuperar la historia

Con `modo=historico`, la tarea `cargar_bronce` vuelve a leer todos los lotes confirmados del volumen y los anexa a las tablas. No pide datos nuevos a la fuente.

## Cambiar una tabla

1. Edita [`schema/alcance.json`](../datagen/conector/schema/alcance.json) (qué tablas entran) o [`schema/sgh_origen.json`](../datagen/conector/schema/sgh_origen.json) (sus columnas).
2. Genera contratos, SQL de extracción y lectores de Bronze, desde `datagen/conector`:

   ```powershell
   python -B _tools/generar_extraccion.py
   ```

3. Si la tabla la llenan los datos inventados, agrega su SQL en [`sintetica/`](../datagen/conector/sintetica).

## Pruebas

Desde la raíz, sin Databricks:

```powershell
$env:PYTHONPATH = "datagen/conector"
python -m unittest discover -s tests
```
