# Eventos

Convierte la historia de las citas en un flujo de mensajes, como los de Kafka, y lo procesa en streaming. No hace falta un Kafka: los mensajes llegan como archivos a un volumen.

```mermaid
flowchart LR
  A["Citas de Gold"] --> B["Simulador<br/>job"]
  B --> C["Volumen<br/>bronze.eventos.kafka"]
  C --> D["bronze.eventos.mensajes<br/>Auto Loader"]
  D --> E["silver.eventos<br/>sin repetidos"]
  E --> F["gold.eventos.recorrido_citas<br/>vista"]
  F --> G["SGH · Eventos en vivo"]
```

## Piezas

| Pieza | Qué hace |
| --- | --- |
| [`sql/citas.sql`](sql/citas.sql) | Arma los hitos de cada cita entre `desde` y `hasta`, con su hora |
| [Simulador](notebooks/simulador.py) | Los envía en orden, por grupos, como mensajes con `topic`, `partition`, `offset`, `key`, `timestamp` y `value` |
| [`sql/pipeline.sql`](sql/pipeline.sql) | Bronze guarda cada mensaje. Silver lee el JSON, descarta lo inválido y deja un registro por `event_id` |
| [`gold/sql/eventos.sql`](../gold/sql/eventos.sql) | Una vista con una fila por cita y sus hitos. Muestra al instante lo que procesó el pipeline |

## Eventos

| Tópico | Evento | Hora |
| --- | --- | --- |
| `sgh.citas.eventos` | `appointment_booked` | Cuando se creó la cita |
| | `appointment_rescheduled` | Última reprogramación |
| | `appointment_cancelled` | Cuando se canceló |
| | `patient_checked_in` | Llegada del paciente |
| | `patient_no_show` | 15 minutos después de su hora, si no vino |
| `sgh.atencion.eventos` | `triage_completed` | Triaje registrado |
| | `refraction_completed` | Refracción registrada |
| | `consultation_completed` | Consulta registrada |

Si el paciente vino o no lo decide la [regla única de asistencia](../../../docs/04-gold.md#regla-única-de-asistencia): triaje, refracción, consulta o un cobro de su cita.

## Como en un flujo de mensajes

- 2 % de los mensajes llegan repetidos, con otro `offset`.
- 3 % llegan un ciclo tarde.
- Cada hito tiene siempre el mismo `event_id`. Reenviar un rango no duplica nada.
- Los mensajes llevan códigos, no nombres ni montos. El dashboard cruza los nombres con la máscara de cada rol.

## Usarlo

Todo es manual. Necesita Gold ya cargado.

1. Ejecuta el simulador.
2. Ejecuta el pipeline `SGH - eventos`.
3. Abre el dashboard **SGH · Eventos en vivo** y actualízalo. Gold no hay que recalcularlo: es una vista.

```powershell
databricks bundle run simulador -p <perfil> --params desde=<AAAA-MM-DD>,hasta=<AAAA-MM-DD>
databricks bundle run eventos -p <perfil>
```

| Parámetro | Inicial | Qué hace |
| --- | --- | --- |
| `desde`, `hasta` | vacío | Rango de citas. Vacío: todas |
| `solo_nuevos` | `false` | `true`: solo los hitos que aún no están en Silver |
| `eventos_por_ciclo` | 100 | Hitos por envío |
| `intervalo_segundos` | 30 | Pausa entre envíos |
| `duracion_minutos` | 2 | Cuánto dura |
| `duplicados_pct`, `atrasados_pct` | 2 y 3 | Mensajes repetidos y atrasados |

- El tope es de 500 hitos por cada segundo de intervalo.
- Si se acaban los hitos, los envíos restantes van vacíos.
- Al terminar, el notebook dice cuántos hitos quedaron sin enviar.

## Con un Kafka de verdad

Solo cambiaría la lectura de `bronze.eventos.mensajes`. Silver y Gold seguirían igual, porque el formato del mensaje es el mismo.
