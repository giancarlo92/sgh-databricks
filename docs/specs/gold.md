# Gold

## Qué hace

Calcula los hechos, las dimensiones y las métricas que usan los dashboards, Genie y los pronósticos.

## Entradas y salidas

| Entrada | Salida |
| --- | --- |
| Tablas de Silver | 31 vistas materializadas y la vista `gold.eventos.recorrido_citas` (pipeline `SGH - gold`) |
| Vistas materializadas | 14 vistas métricas con 64 medidas (job `SGH - Métricas gold`) |
| Motivos de consulta escritos | `gold.atenciones.motivos_consulta` (job `SGH - Motivos de consulta`) |

## Reglas

- Cada tabla tiene un grano fijo, escrito en [Gold](../04-gold.md#tablas-y-grano).
- El día operativo es el de `America/Lima`.
- La historia SCD 2 se cruza con `[desde, hasta)`.
- Un solo lugar decide si el paciente vino: `asistencia_citas`. Vino si hay triaje, refracción, consulta o un cobro válido de su cita.
- La feature table nunca ve la cita que se quiere estudiar ni las posteriores.
- Las tasas salen como fracción y dividen medidas del mismo corte.
- Las máscaras y los filtros por rol se declaran en el SQL. Por eso `SGH - Seguridad` va antes.
- La IA recibe solo los textos que aún no tienen resultado.

## Cómo se comprueba

El job `SGH - Verificación gold`:

| Parte | Cantidad |
| --- | ---: |
| Pruebas de grano, importes, relaciones y futuro | 103 |
| Medidas consultadas | 64 |
| Consultas de inicio y reportes | 19 |

Falla si algo da ERROR.
