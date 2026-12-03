# Consumo y Genie

## Qué hace

Muestra Gold en 8 dashboards y responde preguntas en español con un espacio de Genie.

## Entradas y salidas

| Pieza | Lee | Entrega |
| --- | --- | --- |
| Dashboards | Solo el catálogo `gold` | Gráficos y tablas con filtros de fechas y sede |
| Genie `SGH · Pregunta a Gold` | 17 objetos: 10 vistas métricas, 3 hechos y 4 dimensiones | Respuesta en texto y su SQL |

Código: [`consumo/`](../../consumo/README.md).

## Reglas

- Los dashboards son para personas no técnicas: gráficos simples y preguntas claras.
- Las consultas están en `consumo/sql`. Los archivos `.lvdash.json` se generan, no se editan.
- Los widgets no suman ni cuentan: muestran lo que ya calculó el SQL.
- Genie no ve datos personales de pacientes, cortes diarios, eventos ni pronósticos.
- Genie responde solo sobre la gestión de la clínica: no da consejos médicos ni pronósticos.
- Todo respeta las máscaras de quien consulta.
- Genie se despliega cuando sus tablas ya existen.

## Cómo se comprueba

- Genie: 42 preguntas con su SQL esperado y la evaluación de benchmarks. [Resultados](../../consumo/genie_benchmark.md)
- Dashboards: las 19 consultas de inicio y reportes se prueban en `SGH - Verificación gold`.
- Después de una carga, actualizar el dashboard: guarda resultados.
