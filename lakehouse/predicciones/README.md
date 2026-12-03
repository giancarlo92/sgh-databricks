# SGH · Pronósticos

El job **SGH - Pronósticos** estima los próximos 3 meses de cinco series diarias. Varios modelos compiten y gana el que menos se equivoca. Es manual y también un paso de [SGH - Carga completa](../orquestacion/README.md).

## Qué pronostica

| Serie | Fuente | Por sede |
| --- | --- | --- |
| Atenciones | `gold.atenciones.flujo_atenciones`, por fecha de admisión | Cada sede y el total |
| Citas | `gold.agendamiento_medico.fact_citas`, por fecha programada | Cada sede y el total |
| Recaudación (S/) | `gold.economia.fact_movimientos_caja` | Cada sede y el total |
| Unidades vendidas | `gold.farmacia.fact_venta_linea`, ventas completadas | Solo el total |
| Importe vendido (S/) | `gold.farmacia.fact_venta_linea`, ventas completadas | Solo el total |

## Tareas del job

| Tarea | Lenguaje | Qué hace |
| --- | --- | --- |
| `tablas` | SQL | [`sql/tablas.sql`](sql/tablas.sql) crea las tablas de resultado con su filtro por rol |
| `pronosticar` | Python | El [notebook](notebooks/pronosticos.py) compara los modelos y publica |

Los datos se leen con [`sql/corte.sql`](sql/corte.sql) y [`sql/series.sql`](sql/series.sql). Python es necesario porque los modelos son librerías de Python.

## Cómo funciona

```mermaid
flowchart LR
  A["1 · Armar cada serie<br/>día a día"] --> B["2 · Torneo<br/>con fechas pasadas"]
  B --> C["3 · El ganador pronostica<br/>3 meses"]
  C --> D["4 · Rango y confianza"]
  D --> E["5 · Guardar todo<br/>con su fecha"]
```

### 1. Armar la serie

- Llega hasta la **fecha de corte**, el último día con actividad.
- Empieza en el primer mes con actividad normal. Un primer mes incompleto se descarta.
- Un día sin actividad vale 0.

### 2. Torneo

Cada modelo se para en varias fechas pasadas, una por semana, pronostica 12 semanas y se compara con lo que pasó. **Nunca ve nada posterior a su fecha.**

- Las 12 semanas se miden en tres bloques de 28 días: 1er, 2do y 3er mes.
- Un bloque cuenta si tiene al menos 21 días con datos.
- Entrena con al menos 28 días.
- La última fecha de partida queda 4 semanas antes del corte.
- El **error de un mes** es la suma de las diferencias dividida entre la suma de lo que pasó. Así un mes casi vacío no lo dispara.
- Gana el menor **error medio**. Un empate lo decide el error día a día (WAPE).

| Modelo | Qué hace |
| --- | --- |
| Semana anterior | Repite la última semana |
| Promedio 4 semanas | Promedia las últimas 4 semanas, por día de la semana |
| Promedio 4 semanas con feriados | Igual, y baja los feriados |
| Promedio diario 28 días | El mismo valor cada día |
| ETS | Suavizado con patrón semanal |
| ARIMA | Modelo estadístico clásico con patrón semanal |
| Prophet con feriados | Tendencia, patrón semanal y feriados de Perú |
| Chronos-2 | Modelo de IA ya entrenado con muchas series. No se entrena con estos datos |
| Combinado | Promedio de *Promedio 4 semanas con feriados*, ETS y Chronos-2 |

Cada serie y cada sede tienen su propio ganador. Por eso la suma de las sedes puede no ser igual al total.

### 3. Pronóstico

El ganador entrena con toda la serie y pronostica hasta el fin del tercer mes después del corte.

### 4. Rango y confianza

El **rango** usa el mayor error del ganador en cada mes. Tiene un mínimo de 5 % y nunca es más angosto que el del mes anterior.

| Confianza | Error medio | En el dashboard |
| --- | --- | --- |
| Alta | Hasta 15 % | Muestra el pronóstico |
| Media | Hasta 30 % | Muestra el pronóstico |
| Baja | Más de 30 % | Muestra solo lo que ya pasó |

### 5. Resultado

| Tabla | Contenido |
| --- | --- |
| `gold.predicciones.pronosticos` | Serie, sede, fecha, valor, mínimo, máximo y modelo. El tipo es `Real` (lo que pasó), `Pronóstico` o `Prueba` |
| `gold.predicciones.evaluacion` | Error de cada modelo por mes, error medio, WAPE, ganador y confianza |

- `Prueba` guarda lo que cada modelo habría dicho en un cierre pasado, para compararlo.
- Cada corrida se agrega con su `generado_en`. Los dashboards leen la última.
- Los errores del ganador también quedan en el experimento de MLflow `sgh-pronosticos`.
- No se registran modelos en Unity Catalog, para cuidar el cupo.

## Con cuántos meses usarlo

| Meses de datos | Qué pasa |
| --- | --- |
| Menos de 3 | Puede fallar: no alcanza para entrenar y medir |
| 3 | Funciona, pero el 3er mes casi no se puede medir |
| 6 o más | El torneo mide los tres meses desde más fechas |

Con una serie larga (180 días o más) puede hacerse otra prueba, solo de estudio, que incluye Prophet con temporada anual. No decide el ganador.

Los parámetros `real_desde` y `generada_hasta` sirven cuando una parte de la historia es una copia y no debe entrar al torneo. Con datos inventados van vacíos: cuenta toda la serie.

## Librerías

El notebook instala `torch` (CPU), `chronos-forecasting`, `prophet`, `statsforecast` y `holidays`. La primera vez descarga Chronos-2 desde Hugging Face.

Se descartaron dos opciones:

- **TimesFM:** rompe librerías del entorno serverless.
- **`ai_forecast`:** en Free Edition no funciona desde notebooks.

## Ejecutar

Desde la raíz:

```powershell
databricks bundle run pronosticos -p <perfil>
```

**Prueba pequeña.** Con `solo`, corre una serie, muestra el torneo y no publica:

```powershell
databricks bundle run pronosticos -p <perfil> --notebook-params "solo=Atenciones|Todas"
```

## Modelo de ausencias: evaluación

Se probó si un modelo puede anticipar qué paciente faltará. **No se construyó.**

| Punto | Decisión |
| --- | --- |
| Qué se quería | La probabilidad de que cada cita termine en ausencia |
| Datos | La [consulta](../transformations/gold/consultas/features_asistencia_a_fecha.sql) sobre la [feature table](../../docs/04-gold.md#feature-table-de-asistencia), que no ve el futuro |
| División | Por fecha: se aprende del pasado y se prueba con lo posterior. Nunca al azar |
| Referencia | La tasa de ausencia de cada servicio |
| Modelos | Regresión logística y árboles de gradiente |
| Resultado | Ninguno superó a la tasa por servicio |

La señal está más en el servicio que en el paciente. Con poco historial por paciente, una tabla simple dice lo mismo que el modelo. El dashboard [SGH · Ausencias](../../consumo/README.md) muestra esa descripción.

Para construirlo harían falta más meses, más reservas con anticipación y más pacientes que vuelvan. [Ideas](../../docs/extra-modelos-predictivos.md)
