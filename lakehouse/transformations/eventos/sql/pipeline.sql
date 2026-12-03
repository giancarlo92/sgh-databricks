-- Pipeline SGH - eventos. Lee en streaming los mensajes tipo Kafka que deja el simulador en el volumen
-- bronze.eventos.kafka (hitos reales de las citas de Gold) y publica:
--   Bronze · bronze.eventos.mensajes: cada mensaje tal como llegó (topic, partition, offset, key, timestamp, value).
--   Silver · silver.eventos.eventos_cita y eventos_atencion: un registro por event_id. Un mensaje repetido
--            (Kafka entrega al menos una vez) no duplica el evento y uno atrasado entra en su lugar.
-- Si mañana los eventos llegan de Kafka o Event Hubs reales, solo cambia la lectura de Bronze.

CREATE OR REFRESH STREAMING TABLE bronze.eventos.mensajes
COMMENT 'Mensajes de los tópicos de eventos de SGH tal como llegaron, uno por fila'
AS
SELECT topic, `partition`, `offset`, key, `timestamp` AS enviado_at, value,
       _metadata.file_path AS archivo, current_timestamp() AS ingerido_at
FROM STREAM read_files(
  '/Volumes/bronze/eventos/kafka/',
  format => 'json',
  pathGlobFilter => '*.json',
  schema => 'topic STRING, partition INT, offset BIGINT, key STRING, timestamp TIMESTAMP, value STRING'
);

-- Citas: reserva, reprogramación, cancelación, llegada y ausencia.
CREATE TEMPORARY VIEW eventos_cita_entrantes (
  CONSTRAINT evento_identificado EXPECT (event_id IS NOT NULL AND appointment_id IS NOT NULL) ON VIOLATION DROP ROW,
  CONSTRAINT tipo_valido EXPECT (event_type IN ('appointment_booked', 'appointment_rescheduled',
    'appointment_cancelled', 'patient_checked_in', 'patient_no_show')) ON VIOLATION DROP ROW,
  CONSTRAINT con_hora EXPECT (occurred_at IS NOT NULL) ON VIOLATION DROP ROW
)
AS
SELECT e.event_id, e.event_type, CAST(e.occurred_at AS TIMESTAMP) AS occurred_at, m.enviado_at AS recorded_at,
       e.correlation_id, e.sequence_number, e.schema_version, e.producer, e.appointment_id, e.patient_id,
       CAST(e.scheduled_for AS TIMESTAMP) AS scheduled_for, e.sede, e.especialidad, e.profesional_id,
       m.`partition`, m.`offset`, e.producer = 'sgh_simulador' AS es_simulado
FROM (
  SELECT *, from_json(value, 'event_id STRING, event_type STRING, occurred_at STRING, sequence_number INT,
    schema_version INT, producer STRING, correlation_id STRING, appointment_id BIGINT, patient_id BIGINT,
    scheduled_for STRING, sede STRING, especialidad STRING, profesional_id STRING') AS e
  FROM STREAM(bronze.eventos.mensajes)
  WHERE topic = 'sgh.citas.eventos'
) AS m;

CREATE OR REFRESH STREAMING TABLE silver.eventos.eventos_cita
COMMENT 'Un registro por evento de cita, sin repetidos';

CREATE FLOW aplicar_eventos_cita AS AUTO CDC INTO silver.eventos.eventos_cita
FROM STREAM(eventos_cita_entrantes)
KEYS (event_id)
SEQUENCE BY `offset`
STORED AS SCD TYPE 1;

-- Circuito clínico: triaje, refracción y consulta.
CREATE TEMPORARY VIEW eventos_atencion_entrantes (
  CONSTRAINT evento_identificado EXPECT (event_id IS NOT NULL AND appointment_id IS NOT NULL) ON VIOLATION DROP ROW,
  CONSTRAINT tipo_valido EXPECT (event_type IN ('triage_completed', 'refraction_completed',
    'consultation_completed')) ON VIOLATION DROP ROW,
  CONSTRAINT con_hora EXPECT (occurred_at IS NOT NULL) ON VIOLATION DROP ROW
)
AS
SELECT e.event_id, e.event_type, CAST(e.occurred_at AS TIMESTAMP) AS occurred_at, m.enviado_at AS recorded_at,
       e.correlation_id, e.sequence_number, e.schema_version, e.producer, e.appointment_id, e.patient_id,
       e.clinical_attention_id, e.encounter_id, e.sede, e.especialidad, e.profesional_id,
       m.`partition`, m.`offset`, e.producer = 'sgh_simulador' AS es_simulado
FROM (
  SELECT *, from_json(value, 'event_id STRING, event_type STRING, occurred_at STRING, sequence_number INT,
    schema_version INT, producer STRING, correlation_id STRING, appointment_id BIGINT, patient_id BIGINT,
    clinical_attention_id BIGINT, encounter_id BIGINT, sede STRING, especialidad STRING,
    profesional_id STRING') AS e
  FROM STREAM(bronze.eventos.mensajes)
  WHERE topic = 'sgh.atencion.eventos'
) AS m;

CREATE OR REFRESH STREAMING TABLE silver.eventos.eventos_atencion
COMMENT 'Un registro por evento del circuito clínico, sin repetidos';

CREATE FLOW aplicar_eventos_atencion AS AUTO CDC INTO silver.eventos.eventos_atencion
FROM STREAM(eventos_atencion_entrantes)
KEYS (event_id)
SEQUENCE BY `offset`
STORED AS SCD TYPE 1;
