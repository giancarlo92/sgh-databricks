# SGH · Consumo

Lo que ve la gente: 8 dashboards y un espacio de Genie. Todo lee **solo** el catálogo `gold`. No se crean tablas ni vistas.

## Dashboards

| Dashboard | Pestañas | Quién lo ve |
| --- | --- | --- |
| SGH · Citas y atenciones | Citas, Agenda, Atenciones | gerencia, clínico, analista |
| SGH · Ausencias | Ausencias | gerencia, clínico, analista |
| SGH · Pacientes y cirugías | Pacientes, Cirugías | gerencia, clínico, analista |
| SGH · Caja y recaudación | Recaudación, Cajeros | gerencia, caja y farmacia, analista |
| SGH · Farmacia | Ventas, Inventario, Vencimientos y stock | gerencia, caja y farmacia, analista |
| SGH · Pronósticos | Citas y atenciones, Recaudación, Farmacia | gerencia, analista |
| SGH · Eventos en vivo | Recorrido, Pacientes | gerencia, clínico, analista |
| SGH · Reportes | Diez reportes, una pestaña cada uno | gerencia, clínico, caja y farmacia |

El administrador los ve todos. Se publican sin credenciales del autor: cada persona ve los datos con la máscara de su rol. [Gobierno](../lakehouse/gobierno/README.md)

## Cómo leerlos

- **Filtros.** Fechas es un rango: las dos fechas se incluyen. Sede acepta una o `Todas`. En Pronósticos solo hay Sede.
- **Rango inicial.** Abren con fechas de 2026: Ausencias empieza en agosto y Eventos llega a fin de año. Si tus datos son de otras fechas, cambia el filtro.
- **Datos viejos.** Después de una carga, pulsa actualizar: los dashboards guardan resultados.

### Qué muestra cada uno

| Dashboard | Para tener en cuenta |
| --- | --- |
| Citas y atenciones | Agenda cuenta los cupos hasta el día anterior a la última cita registrada. Los motivos de consulta salen de la clasificación con IA |
| Ausencias | Describe, no predice. Falta quien no tuvo triaje, refracción, consulta ni cobro. [Regla](../docs/04-gold.md#regla-única-de-asistencia) |
| Pacientes y cirugías | Los pacientes nuevos son de toda la institución: el alta no tiene sede. La edad es la del día del alta |
| Caja y recaudación | La sede es la de la caja. «Anulado» es lo cobrado que después se anuló |
| Farmacia | El ranking ordena por unidades. Vencimientos usa el último corte completo |
| Pronósticos | Barras de lo que pasó y lo esperado, con su mínimo y máximo. Con confianza Baja solo muestra lo que pasó. [Método](../lakehouse/predicciones/README.md) |
| Eventos en vivo | Se llena con el [simulador](../lakehouse/transformations/eventos/README.md). Las esperas son medianas: la mitad espera menos |
| Reportes | Réplica de los reportes operativos |

### Reportes

| Sección | Reportes |
| --- | --- |
| Economía | Arqueo de caja, Balance por sede, Contratos de montura |
| Citas | Citas por especialidad |
| Farmacia | Kardex, Ventas del día, Stock, Próximos a vencer, Historial de medicamentos |
| Atenciones | Campaña catarata y pterigión |

Stock, Próximos a vencer e Historial de medicamentos no dependen de las fechas. [Reglas de cada reporte](../docs/04-gold.md#reportes)

## Archivos

| Ruta | Contenido |
| --- | --- |
| [`sql/`](sql) | Las consultas, un archivo por dashboard. Cada una empieza con `-- @dataset <nombre>: <título>` y se puede probar en el editor SQL |
| [`dashboards/<tema>.py`](dashboards) | El diseño: pestañas, gráficos y posiciones. Sin SQL |
| [`dashboards/lakeview.py`](dashboards/lakeview.py) | Arma filtros, indicadores, gráficos y tablas |
| [`dashboards/comun.py`](dashboards/comun.py) | Fechas iniciales y formatos |
| `dashboards/*.lvdash.json` | Los dashboards generados. **No se editan a mano** |
| [`resources/dashboards.yml`](resources/dashboards.yml) | Un recurso y sus permisos por dashboard |
| [`resources/genie.yml`](resources/genie.yml) | El espacio de Genie y su benchmark |

Los gráficos solo muestran columnas. Las sumas, las tasas y los meses vienen calculados en el SQL.

### Cambiar un dashboard

1. Edita su SQL o su diseño.
2. Genera el archivo, desde `consumo`:

   ```powershell
   python -B dashboards/caja.py
   ```

3. Despliega desde la raíz con `python scripts/desplegar.py -p <perfil>`.

## Genie

`SGH · Pregunta a Gold` responde preguntas de gestión en español. Está definido como código.

| Punto | Detalle |
| --- | --- |
| Qué ve | 17 objetos: 10 vistas métricas, 3 hechos y 4 dimensiones |
| Qué no ve | Pacientes, cortes diarios, eventos ni pronósticos |
| Instrucciones | Idioma, reglas de las medidas y alcance |
| Ejemplos | 9 consultas que enseñan las reglas difíciles |
| Benchmark | 42 preguntas con su SQL esperado. [Método y resultados](genie_benchmark.md) |
| Permisos | Los cuatro grupos `sgh_*` pueden preguntar |

- Consulta con el usuario que pregunta: un clínico recibe 0 filas de caja y un analista ve nombres abreviados.
- No da consejos médicos, no hace pronósticos y no modifica datos.
- El modelo lo elige Databricks. Lo que se ajusta es lo que Genie lee: tablas, comentarios, instrucciones y ejemplos.
- Entra en el segundo despliegue, cuando las vistas métricas ya existen. [Desplegar](../docs/desplegar.md#5-métricas-y-genie)
