# Extra · Modelos predictivos

Qué se puede predecir con estos datos, qué está construido y qué no.

| Idea | Estado |
| --- | --- |
| Pronóstico de citas, atenciones, recaudación y farmacia | **Construido** |
| Historial de asistencia sin ver el futuro (feature table) | **Construido** |
| Modelo que anticipe ausencias | Evaluado y **no construido** |
| Modelos por paciente e imágenes | Ideas para más adelante |

## Pronósticos

El job `SGH - Pronósticos` estima los próximos 3 meses de cinco series diarias. Varios modelos compiten en un torneo: cada uno pronostica desde fechas pasadas y se compara con lo que pasó después. Gana el de menor error. [Cómo funciona](../lakehouse/predicciones/README.md)

Por qué un torneo:

- **Un modelo complejo no siempre gana.** Con poca historia, un promedio de las últimas semanas puede ser mejor.
- **Cada serie es distinta.** Las citas siguen el día de la semana; la recaudación salta más.
- **Se repite en cada ejecución.** Con más datos puede ganar otro modelo.

Reglas para creer en un pronóstico:

| Regla | Motivo |
| --- | --- |
| Probar siempre con fechas posteriores a las del entrenamiento | Dividir al azar deja ver el futuro |
| Comparar con una referencia simple | Si no la supera, no aporta |
| Mostrar un rango, no solo un número | El rango dice cuánto puede fallar |
| No mostrar lo que tiene confianza baja | Un número malo confunde más que ninguno |

Los datos inventados siguen las reglas de su código. Sirven para ver el método funcionando, no para sacar conclusiones sobre clínicas.

## Modelo de ausencias

Se evaluó si un modelo puede anticipar qué paciente faltará a su cita. Se usó la [feature table de asistencia](04-gold.md#feature-table-de-asistencia) y una división por fecha.

**Resultado: ningún modelo superó a una tabla simple con la tasa de ausencia de cada servicio.** Por eso no se construyó. El dashboard `SGH · Ausencias` solo describe lo que pasó.

Se construiría si:

- Hay más meses de datos, con suficientes ausencias para medir bien.
- Más citas se reservan con días de anticipación, para poder avisar.
- Más pacientes vuelven, para que su historial pese.
- Supera a la tasa por servicio en una prueba por fecha, con una diferencia clara.

## Ideas por paciente

Ninguna está construida. Todas necesitan datos clínicos revisados por especialistas. Los datos inventados no sirven para entrenarlas.

| Idea | Qué estimaría | Qué falta |
| --- | --- | --- |
| Reconsulta por catarata o pterigión | Si el paciente vuelve en 30 días | Más visitas repetidas |
| Evolución de la refracción | La próxima medición del mismo ojo | Varias mediciones por ojo |
| Próxima dispensación | Si volverá por el mismo producto | Compras repetidas |
| Pterigión en imágenes | Qué fotos revisar primero | Fotos etiquetadas. [Estudio](https://pubmed.ncbi.nlm.nih.gov/34244208/) |
| Riesgo de glaucoma | Riesgo con examen estructurado | Presión, espesor corneal, nervio y campo visual. [OHTS–EGPS](https://pmc.ncbi.nlm.nih.gov/articles/PMC1995665/) |
| Detección de estrabismo | Desviación en fotos estandarizadas | Fotos y medición clínica. [Estudio](https://pubmed.ncbi.nlm.nih.gov/41825684/) |

Un modelo que sugiera diagnósticos requiere, además, evaluar su calibración y sus errores. [TRIPOD+AI](https://pmc.ncbi.nlm.nih.gov/articles/PMC11019967/)

## Para leer más

- [Evaluar pronósticos por horizonte](https://www.robjhyndman.com/papers/forecast-accuracy.pdf)
- [Cruces temporales en Databricks](https://docs.databricks.com/aws/en/machine-learning/feature-store/time-series)
- [Feature tables en Unity Catalog](https://docs.databricks.com/aws/en/machine-learning/feature-store/uc/feature-tables-uc)
