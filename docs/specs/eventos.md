# Eventos

## Qué hace

Convierte la historia de las citas en un flujo de mensajes, como si llegaran por Kafka, y lo procesa en streaming.

## Entradas y salidas

| Paso | Entrada | Salida |
| --- | --- | --- |
| Simulador (job) | Citas y atenciones de Gold | Mensajes JSON en el volumen `bronze.eventos.kafka` |
| Pipeline `SGH - eventos` | Mensajes | `bronze.eventos.mensajes`, `silver.eventos.eventos_cita` y `eventos_atencion` |
| Vista de Gold | Silver de eventos | `gold.eventos.recorrido_citas` |

| Tópico | Eventos |
| --- | --- |
| `sgh.citas.eventos` | Reserva, reprogramación, cancelación, llegada y no asistió |
| `sgh.atencion.eventos` | Triaje, refracción y consulta completados |

## Reglas

- Cada hito tiene siempre el mismo `event_id`: reenviar no duplica.
- A propósito, 2 % de los mensajes llegan repetidos y 3 % atrasados.
- Silver descarta mensajes inválidos y deja un registro por `event_id`.
- «Llegó» y «no asistió» siguen la regla única de `asistencia_citas`.
- Máximo 500 hitos por segundo de intervalo.
- Los mensajes y la vista no tienen nombres ni montos.
- El simulador no es parte de la carga completa.

## Cómo se comprueba

- En `recorrido_citas`, `coincide_con_sgh` dice si los eventos y la regla dan lo mismo.
- Enviar dos veces el mismo rango no cambia el número de eventos en Silver.

Más detalle: [Eventos](../../lakehouse/transformations/eventos/README.md)
