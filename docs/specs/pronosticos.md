# Pronósticos

## Qué hace

Estima los próximos 3 meses de cinco series diarias. Varios modelos compiten y publica el que menos se equivoca.

## Entradas y salidas

| Serie | Fuente en Gold | Por sede |
| --- | --- | --- |
| Atenciones | `flujo_atenciones` | Sí, y total |
| Citas | `fact_citas` | Sí, y total |
| Recaudación (S/) | `fact_movimientos_caja` | Sí, y total |
| Unidades vendidas | `fact_venta_linea` | Solo total |
| Importe vendido (S/) | `fact_venta_linea` | Solo total |

Salidas: `gold.predicciones.pronosticos` y `gold.predicciones.evaluacion`. Job: `SGH - Pronósticos`.

## Reglas

- Cada modelo pronostica 12 semanas desde fechas pasadas y solo ve lo anterior a cada fecha.
- Hace falta un mínimo de 28 días para entrenar y 28 para medir.
- Gana el menor error medio. Un empate lo decide el error día a día.
- El rango usa el mayor error del ganador, con un mínimo de 5 %.
- Confianza: Alta hasta 15 %, Media hasta 30 %, Baja más de 30 %. Con Baja, el dashboard no muestra el pronóstico.
- Cada corrida se agrega. Los dashboards leen la última.
- No se registran modelos en Unity Catalog, para cuidar el cupo.

## Cómo se comprueba

- `evaluacion` guarda el error de cada modelo.
- En `pronosticos`, las filas `Prueba` comparan con lo que pasó.
- El parámetro `solo` corre una serie sin publicar.

Más detalle: [Pronósticos](../../lakehouse/predicciones/README.md)
