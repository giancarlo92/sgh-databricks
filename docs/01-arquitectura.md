# 01 · Arquitectura

SGH lleva los datos de una clínica oftalmológica ficticia desde su origen hasta dashboards y preguntas en español. Usa tres capas, una por catálogo de Unity Catalog: `bronze`, `silver` y `gold`.

## Vista general

```mermaid
flowchart TD
  F1["Datos inventados<br/>fuente_sintetica.py"] --> V
  F2["Base PostgreSQL<br/>worker.py, opcional"] --> V
  V["Volumen bronze.módulo.ingesta<br/>JSONL, huellas y recibos"] --> B["Bronze · 8 jobs<br/>tablas de solo anexado"]
  B --> S["Silver · 8 jobs y 8 pipelines<br/>tipos, reglas, SCD 1 y SCD 2"]
  S --> Q["silver.configuracion.cuarentena"]
  S --> G["Gold · 1 pipeline<br/>31 vistas materializadas"]
  G --> M["14 vistas métricas"]
  G --> P["Pronósticos"]
  G --> I["Motivos de consulta con IA"]
  G --> K["Simulador de eventos"]
  K --> E["Pipeline de eventos"]
  E --> G
  M --> C["Dashboards y Genie"]
  G --> C
  P --> C
  I --> C
```

## Módulos

Cada catálogo tiene los mismos nueve esquemas.

| Esquema | Tema |
| --- | --- |
| `admision` | Pacientes |
| `agendamiento_medico` | Citas y horarios |
| `atenciones` | Triaje, refracción, consulta, diagnósticos y recetas |
| `centro_quirurgico` | Programación, partes y suspensiones |
| `economia` | Caja, comprobantes, cuotas y egresos |
| `farmacia` | Productos, ventas, inventario y monturas |
| `personal` | Profesionales y especialidades |
| `configuracion` | Sedes, servicios, tarifas y catálogos |
| `eventos` | Citas y atenciones como flujo de eventos |

Gold tiene además `gold.predicciones` y `gold.seguridad`. Los crean sus propios jobs.

## El camino de un dato

1. **Pedido.** El job de ingesta deja un pedido en el volumen del módulo.
2. **Lote.** La fuente responde con un archivo JSONL por tabla y un recibo con filas y huella de cada archivo.
3. **Bronze.** El job anexa el lote a las tablas Delta. Comprueba filas, claves y columnas, y solo entonces lo confirma.
4. **Silver.** Convierte cada columna a su tipo, aplica las reglas y guarda la historia de las tablas que la necesitan. Lo que no cumple va a la cuarentena.
5. **Gold.** Un pipeline calcula hechos, dimensiones y la regla única de asistencia.
6. **Consumo.** Los dashboards y Genie leen solo Gold, con la máscara del rol de cada persona.

## Dos fuentes, un contrato

| | Datos inventados | Base PostgreSQL |
| --- | --- | --- |
| Código | [`fuente_sintetica.py`](../datagen/conector/fuente_sintetica.py), [`sintetica/`](../datagen/conector/sintetica) | [`worker.py`](../datagen/conector/worker.py), [`postgres/`](../datagen/conector/postgres), [`docker/`](../datagen/conector/docker) |
| Dónde corre | En la tarea `solicitar_lotes` de cada job | En un contenedor fuera de Databricks |
| Lectura | SQL repetible: las mismas filas para el mismo día | Una transacción `REPEATABLE READ READ ONLY` |
| Despliegue | `databricks.yml` de la raíz | Aparte y opcional |

Las dos usan los mismos [contratos](../datagen/conector/contracts) (110 tablas, 962 columnas), el mismo código de lotes ([`batches.py`](../datagen/conector/batches.py)), las mismas huellas y el mismo recibo. Un volumen recibe lotes de **una sola** fuente.

## Qué se publica

| Capa | Objetos |
| --- | --- |
| Bronze | 110 tablas Delta de solo anexado y la de eventos |
| Silver | 42 tablas con AUTO CDC, 47 tablas por lotes, la cuarentena y 2 de eventos. De ellas, 15 son SCD 2 |
| Gold | 31 vistas materializadas, 1 vista de eventos, la tabla de motivos de consulta, 14 vistas métricas y 2 tablas de pronósticos |
| Consumo | 8 dashboards y 1 espacio de Genie |

## Cómputo

| Pieza | Cómputo |
| --- | --- |
| Pipelines de Silver, Gold y eventos | Lakeflow serverless, SQL |
| Seguridad, métricas y verificación | SQL warehouse |
| Ingesta, pronósticos y simulador | Notebooks serverless en Python |

Todo es manual: ningún job tiene horario. [SGH - Carga completa](../lakehouse/orquestacion/README.md) ejecuta todo en orden.

## Privacidad

El conector copia todas las columnas del contrato, sin recortar. Bronze y Silver no se comparten. Los datos personales se ocultan en Gold, según el rol. [Gobierno](../lakehouse/gobierno/README.md)

## Un solo despliegue

Un [`databricks.yml`](../databricks.yml) en la raíz reúne los recursos de todas las carpetas. Tiene dos destinos: `sintetico`, con datos inventados, para cualquier cuenta, y `base`, solo para las cuentas propias; `scripts/desplegar.py` elige según la cuenta. No lleva la dirección de ninguna cuenta: la toma del perfil o de las variables `DATABRICKS_HOST` y `DATABRICKS_TOKEN`. [Desplegar](desplegar.md)
