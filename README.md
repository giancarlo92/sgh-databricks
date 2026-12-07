# SGH · Lakehouse de una clínica oftalmológica

SGH es un proyecto de aprendizaje. Construye en Databricks un lakehouse completo para el sistema de gestión hospitalaria de una **clínica oftalmológica ficticia**. Todos los pacientes, médicos, citas, ventas y cobros **los inventa el código**: no hay que conseguir ningún dato para probarlo.

Funciona en **Databricks Free Edition** y se despliega con un solo comando.

## Qué resuelve

Una clínica trabaja con muchos módulos: admisión, citas, atenciones, cirugías, caja, farmacia, personal y configuración. Cada uno guarda sus tablas por separado. Este proyecto las junta para responder preguntas como estas:

- ¿Cuántas citas hubo y cuántas se atendieron en cada sede?
- ¿Cuánto se recaudó y cuánto salió de caja?
- ¿Qué medicamentos están por vencer o por debajo del stock mínimo?
- ¿Qué pacientes faltan más a sus citas?
- ¿Cuántas atenciones se esperan el próximo mes?

Además, cada persona ve solo lo que su rol permite: un analista no ve nombres de pacientes y un médico no ve montos.

## Arquitectura

```mermaid
flowchart LR
  subgraph F["Dos fuentes, mismos contratos"]
    A["Datos inventados<br/>dentro de Databricks"]
    B["Base PostgreSQL<br/>conector Docker, opcional"]
  end
  A --> V["Volúmenes de ingesta<br/>lotes, huellas y recibos"]
  B --> V
  V --> BR["Bronze<br/>copia fiel de cada lote"]
  BR --> SI["Silver<br/>tipos, reglas, historia"]
  SI --> GO["Gold<br/>hechos, dimensiones y métricas"]
  S["Simulador de eventos"] --> E["Pipeline de eventos"]
  E --> GO
  GO --> D["8 dashboards"]
  GO --> G["Genie: preguntas<br/>en español"]
  GO --> P["Pronósticos"]
  P --> D
```

| Capa | Qué guarda | Más detalle |
| --- | --- | --- |
| Bronze | Cada lote tal como llegó: 110 tablas, todo como texto, sin borrar nada | [Bronze](docs/02-bronze.md) |
| Silver | Datos con su tipo, revisados con reglas. 15 tablas guardan su historia (SCD 2) | [Silver](docs/03-silver.md) |
| Gold | 31 vistas materializadas y 14 vistas métricas con 64 medidas | [Gold](docs/04-gold.md) |
| Consumo | 8 dashboards y un espacio de Genie | [Consumo](consumo/README.md) |

## Las dos fuentes de datos

El conector tiene dos fuentes. Las dos entregan **lo mismo**: las mismas tablas, los mismos contratos, huellas y recibos. Por eso Bronze, Silver y Gold no cambian según la fuente.

| | a) Datos inventados | b) Base PostgreSQL |
| --- | --- | --- |
| Dónde corre | Dentro de Databricks, en los jobs de ingesta | En un contenedor Docker, fuera de Databricks |
| Código | [`fuente_sintetica.py`](datagen/conector/fuente_sintetica.py) y [`sintetica/*.sql`](datagen/conector/sintetica) | [`worker.py`](datagen/conector/worker.py), [`postgres/`](datagen/conector/postgres) y [`docker/`](datagen/conector/docker) |
| Qué lee | SQL que inventa las filas | Una base con las tablas de SGH, en modo solo lectura |
| Cómo se despliega | Con el [`databricks.yml`](databricks.yml) de la raíz. **Es la que usa esta guía** | El mismo comando, solo en las cuentas propias. [Cómo elige](docs/desplegar.md#10-el-candado) |

Detalle de los [datos inventados](docs/specs/datos-inventados.md) y de la [ingesta](docs/specs/ingesta.md).

## Cómo desplegarlo

Necesitas una cuenta de Databricks Free Edition, la CLI de Databricks 1.16 o superior y Python 3.12.

1. **Conecta tu cuenta.**

   ```powershell
   databricks auth login --host <tu-dirección> -p <perfil>
   ```

2. **Despliega.** Crea los catálogos, los grupos, los jobs, los pipelines y los dashboards.

   ```powershell
   python scripts/desplegar.py -p <perfil>
   ```

3. **Carga los datos** y aplica las métricas.

   ```powershell
   databricks bundle run carga_completa -p <perfil>
   databricks bundle run metricas -p <perfil>
   ```

4. **Despliega otra vez** para que entre Genie, que necesita las métricas ya creadas.

   ```powershell
   python scripts/desplegar.py -p <perfil>
   ```

La guía completa, con roles, más meses de datos y GitHub Actions, está en [Desplegar](docs/desplegar.md).

## Carpetas

| Carpeta | Contenido |
| --- | --- |
| [`databricks.yml`](databricks.yml) | El despliegue completo en un solo archivo |
| [`datagen/conector/`](datagen/conector) | Las dos fuentes, los contratos y el código que arma los lotes |
| [`lakehouse/transformations/`](lakehouse/transformations) | Bronze, Silver, Gold y eventos |
| [`lakehouse/gobierno/`](lakehouse/gobierno/README.md) | Roles, máscaras y permisos |
| [`lakehouse/predicciones/`](lakehouse/predicciones/README.md) | Pronósticos |
| [`lakehouse/asistente/`](lakehouse/asistente/README.md) | Asistente del personal |
| [`lakehouse/orquestacion/`](lakehouse/orquestacion/README.md) | El job que ejecuta todo en orden |
| [`consumo/`](consumo/README.md) | Dashboards y Genie |
| [`scripts/`](scripts) | Despliegue, configuración de GitHub y revisión de datos sensibles |
| [`tests/`](tests) | Pruebas del conector |
| [`docs/`](docs/README.md) | Documentación y especificaciones |

## Decisiones clave

| Decisión | Por qué |
| --- | --- |
| **SCD 2 en 15 tablas** | Un precio o una sede cambian con el tiempo. SCD 2 guarda cada versión con su «desde» y su «hasta», así una venta vieja conserva el precio de su día. |
| **Cuarentena** | Una fila con un error grave no llega a Silver: se guarda aparte con el motivo. Un error leve se publica con una advertencia. |
| **Máscaras por rol** | Se aplican en las tablas de Gold. Los dashboards y Genie las heredan: nadie tiene que repetirlas. |
| **Jobs solo manuales** | Ningún job tiene horario. Así no se gasta cupo sin querer y siempre se sabe quién ejecutó qué. |
| **Ingesta con huellas y recibos** | Cada fila tiene una huella. Solo viajan las altas, los cambios y las bajas, y cada lote se comprueba antes de darlo por bueno. |
| **SQL primero** | Las transformaciones son SQL. Python queda para el conector, los pronósticos y el despliegue. |
| **Un candado** | El despliegue se detiene si la cuenta ya tiene SGH cargado de otra forma. |

## Límites de Free Edition y cómo se resuelven

| Límite | Solución |
| --- | --- |
| No hay grupos de cuenta para dar permisos | Una tabla de roles que las máscaras leen con `current_user()` |
| Cupo de objetos en Unity Catalog | Un solo ambiente y solo las tablas necesarias |
| Un job a la vez | La carga completa ejecuta sus 21 pasos en serie |
| Los dashboards guardan resultados en caché | Actualizar el dashboard después de una carga |
| AI Functions con límite diario | Solo se envían a la IA los textos nuevos |
| No hay Kafka propio | Los eventos llegan como archivos a un volumen |

## Más documentación

- [Índice de la documentación](docs/README.md)
- [Arquitectura](docs/01-arquitectura.md)
- [Despliegue paso a paso](docs/desplegar.md)
- [Especificaciones por tema](docs/README.md#especificaciones)
