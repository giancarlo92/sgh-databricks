-- Citas con el estado actual del origen y el resultado de su cohorte programada.
CREATE OR REFRESH MATERIALIZED VIEW gold.agendamiento_medico.fact_citas (
  cita_id                              INT           COMMENT 'Identificador de la cita en SGH',
  afiliacion_id                        INT           COMMENT 'Paciente de la cita (afiliación)',
  bloque_id                            INT           COMMENT 'Bloque de agenda del profesional en el que se reservó la cita',
  fecha_programada                     DATE          COMMENT 'Día programado de la cita. Fecha para contar citas por día, mes o año',
  hora_inicio                          STRING        COMMENT 'Hora de inicio programada, en hora de Lima',
  hora_fin                             STRING        COMMENT 'Hora de fin programada, en hora de Lima',
  inicio_programado                    TIMESTAMP     COMMENT 'Inicio programado de la cita en UTC',
  fin_programado                       TIMESTAMP     COMMENT 'Fin programado de la cita en UTC',
  estado_cita_id                       SMALLINT      COMMENT 'Código del estado actual de la cita en SGH',
  es_cita_activa                       BOOLEAN       COMMENT 'La cita sigue activa en SGH. Las canceladas pueden quedar inactivas',
  cita_creada_en                       TIMESTAMP     COMMENT 'Instante UTC en que se registró la cita',
  cita_actualizada_en                  TIMESTAMP     COMMENT 'Instante UTC de la última actualización de la cita',
  advertencias_cita                    ARRAY<STRING> COMMENT 'Problemas de calidad detectados en Silver para esta cita',
  sede_id                              INT           COMMENT 'Sede donde se atendió la cita: la de la caja que la cobró o, si no se cobró, la del bloque de agenda. Une con dim_sede',
  sede_bloque_id                       INT           COMMENT 'Sede registrada en el bloque de agenda (vigente a esa fecha o el actual). Puede diferir de sede_id si el bloque tiene la sede equivocada',
  profesional_id                       STRING        COMMENT 'Profesional de la cita según el bloque. Une con dim_profesional.profesional_id',
  especialidad_id                      INT           COMMENT 'Especialidad del bloque de la cita',
  consultorio_id                       INT           COMMENT 'Consultorio del bloque de la cita',
  bloque_vigente_desde                 TIMESTAMP     COMMENT 'Inicio de la versión del bloque usada para la cita',
  bloque_vigente_hasta                 TIMESTAMP     COMMENT 'Fin de la versión del bloque usada para la cita (vacío si sigue vigente)',
  es_bloque_vigente_observado          BOOLEAN       COMMENT 'Hay una versión del bloque vigente en la hora de la cita',
  es_bloque_actual_encontrado          BOOLEAN       COMMENT 'El bloque existe en su versión actual',
  sede_cita_actual_id                  INT           COMMENT 'Sede del bloque en su versión actual, sin mirar la fecha de la cita',
  profesional_cita_actual_id           STRING        COMMENT 'Profesional del bloque en su versión actual',
  consultorio_cita_actual_id           INT           COMMENT 'Consultorio del bloque en su versión actual',
  afiliacion_activa_actual             BOOLEAN       COMMENT 'La afiliación del paciente está activa hoy',
  estado_cita_codigo                   STRING        COMMENT 'Código del estado en minúsculas: reserved, canceled, rescheduled o no-show. SGH no tiene un estado de cita atendida',
  estado_cita                          STRING        COMMENT 'Nombre del estado actual: Reservada, Cancelada o Reprogramada. No indica si se atendió: para eso use es_atendida',
  es_cancelada                         BOOLEAN       COMMENT 'La cita está cancelada',
  es_ausente                           BOOLEAN       COMMENT 'El paciente no se presentó (estado no-show de SGH). Una cita no atendida no es por eso una ausencia',
  es_reprogramada                      BOOLEAN       COMMENT 'La cita se reprogramó al menos una vez',
  numero_reprogramaciones              BIGINT        COMMENT 'Reprogramaciones activas registradas para la cita',
  fecha_programada_original_registrada DATE          COMMENT 'Primera fecha que tuvo la cita antes de reprogramarla',
  ultima_reprogramacion_en             TIMESTAMP     COMMENT 'Instante UTC de la última reprogramación',
  atenciones_activas                   BIGINT        COMMENT 'Atenciones activas vinculadas a la cita',
  atenciones_completadas               BIGINT        COMMENT 'Atenciones vinculadas con un encuentro completado',
  es_atendida                          BOOLEAN       COMMENT 'La cita se atendió: tiene al menos una atención completada. Es la forma de contar citas atendidas',
  primera_atencion_registrada_en       TIMESTAMP     COMMENT 'Instante UTC de la primera atención completada',
  fecha_primera_atencion_registrada    DATE          COMMENT 'Día de Lima de la primera atención completada',
  especialidad                         STRING        COMMENT 'Nombre de la especialidad de la cita',
  es_citada                            BOOLEAN       COMMENT 'Cuenta como cita: activa, cancelada, ausente o atendida. Filtro para el total de citas'
)
COMMENT 'Una fila por cita con su bloque, reprogramaciones y atenciones completadas'
AS
WITH citas AS (
  SELECT
    cita.id AS cita_id,
    cita.affiliation_id AS afiliacion_id,
    cita.physician_schedule_block_id AS bloque_id,
    cita.appointment_date AS fecha_programada,
    cita.start_time AS hora_inicio,
    cita.end_time AS hora_fin,
    to_utc_timestamp(
      TRY_CAST(concat(cita.appointment_date, ' ', cita.start_time) AS TIMESTAMP), 'America/Lima'
    ) AS inicio_programado,
    to_utc_timestamp(
      TRY_CAST(concat(cita.appointment_date, ' ', cita.end_time) AS TIMESTAMP), 'America/Lima'
    ) AS fin_programado,
    cita.appointment_status_id AS estado_cita_id,
    cita.is_active AS es_cita_activa,
    cita.created_at AS cita_creada_en,
    cita.updated_at AS cita_actualizada_en,
    cita.advertencias AS advertencias_cita
  FROM silver.agendamiento_medico.appointments cita
),
bloques_observados AS (
  SELECT
    cita.cita_id,
    bloque.id,
    bloque.branch_id,
    bloque.physician_user_id,
    bloque.clinical_specialty_id,
    bloque.clinical_office_id,
    bloque.__START_AT.snapshot_at AS vigente_desde,
    bloque.__END_AT.snapshot_at AS vigente_hasta
  FROM citas cita
  INNER JOIN silver.agendamiento_medico.physician_schedule_blocks bloque
    ON bloque.id = cita.bloque_id
   AND cita.inicio_programado >= bloque.__START_AT.snapshot_at
   AND (bloque.__END_AT IS NULL OR cita.inicio_programado < bloque.__END_AT.snapshot_at)
  QUALIFY ROW_NUMBER() OVER (PARTITION BY cita.cita_id ORDER BY bloque.__START_AT DESC) = 1
),
reprogramaciones AS (
  SELECT
    appointment_id AS cita_id,
    COUNT(*) AS numero_reprogramaciones,
    MIN_BY(old_appointment_date, struct(created_at, id)) AS fecha_programada_original_registrada,
    MAX(created_at) AS ultima_reprogramacion_en
  FROM silver.agendamiento_medico.appointment_reschedules
  WHERE is_active
  GROUP BY appointment_id
),
atenciones AS (
  SELECT
    atencion.appointment_id AS cita_id,
    COUNT(DISTINCT atencion.id) AS atenciones_activas,
    COUNT(DISTINCT atencion.id) FILTER (WHERE encuentro.es_encuentro_completado) AS atenciones_completadas,
    MIN(encuentro.atencion_registrada_en) FILTER (WHERE encuentro.es_encuentro_completado) AS primera_atencion_registrada_en
  FROM silver.atenciones.clinical_attention atencion
  LEFT JOIN encuentros_activos encuentro ON encuentro.atencion_id = atencion.id
  WHERE atencion.is_active AND atencion.appointment_id IS NOT NULL
  GROUP BY atencion.appointment_id
),
-- La caja que cobró la cuenta de la cita dice en qué sede estuvo el paciente: manda sobre la del bloque.
cobros AS (
  SELECT atencion.appointment_id AS cita_id, max_by(caja.sede_reporte_id, caja.importe_cobrado) AS sede_id
  FROM silver.atenciones.clinical_attention atencion
  INNER JOIN gold.economia.fact_movimientos_caja caja ON caja.cuenta_id = atencion.account_number
  WHERE atencion.is_active AND atencion.appointment_id IS NOT NULL
    AND caja.tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota') AND caja.importe_cobrado > 0
  GROUP BY atencion.appointment_id
),
citas_enriquecidas AS (
  SELECT
    cita.*,
    COALESCE(cobro.sede_id, bloque.branch_id, bloque_actual.branch_id) AS sede_id,
    COALESCE(bloque.branch_id, bloque_actual.branch_id) AS sede_bloque_id,
    COALESCE(bloque.physician_user_id, bloque_actual.physician_user_id) AS profesional_id,
    COALESCE(bloque.clinical_specialty_id, bloque_actual.clinical_specialty_id) AS especialidad_id,
    COALESCE(bloque.clinical_office_id, bloque_actual.clinical_office_id) AS consultorio_id,
    bloque.vigente_desde AS bloque_vigente_desde,
    bloque.vigente_hasta AS bloque_vigente_hasta,
    bloque.id IS NOT NULL AS es_bloque_vigente_observado,
    bloque_actual.id IS NOT NULL AS es_bloque_actual_encontrado,
    bloque_actual.branch_id AS sede_cita_actual_id,
    bloque_actual.physician_user_id AS profesional_cita_actual_id,
    bloque_actual.clinical_office_id AS consultorio_cita_actual_id,
    afiliacion.is_active AS afiliacion_activa_actual,
    lower(trim(estado.code)) AS estado_cita_codigo,
    estado.name AS estado_cita,
    COALESCE(lower(trim(estado.code)) = 'canceled', false) AS es_cancelada,
    COALESCE(lower(trim(estado.code)) = 'no-show', false) AS es_ausente,
    COALESCE(lower(trim(estado.code)) = 'rescheduled', false)
      OR COALESCE(reprogramacion.numero_reprogramaciones, 0) > 0 AS es_reprogramada,
    COALESCE(reprogramacion.numero_reprogramaciones, 0) AS numero_reprogramaciones,
    reprogramacion.fecha_programada_original_registrada,
    reprogramacion.ultima_reprogramacion_en,
    COALESCE(atencion.atenciones_activas, 0) AS atenciones_activas,
    COALESCE(atencion.atenciones_completadas, 0) AS atenciones_completadas,
    COALESCE(atencion.atenciones_completadas, 0) > 0 AS es_atendida,
    atencion.primera_atencion_registrada_en,
    CAST(from_utc_timestamp(atencion.primera_atencion_registrada_en, 'America/Lima') AS DATE)
      AS fecha_primera_atencion_registrada
  FROM citas cita
  LEFT JOIN bloques_observados bloque ON bloque.cita_id = cita.cita_id
  LEFT JOIN silver.agendamiento_medico.physician_schedule_blocks bloque_actual
    ON bloque_actual.id = cita.bloque_id AND bloque_actual.__END_AT IS NULL
  LEFT JOIN silver.agendamiento_medico.appointment_status estado ON estado.id = cita.estado_cita_id
  LEFT JOIN silver.admision.affiliations afiliacion
    ON afiliacion.id = cita.afiliacion_id AND afiliacion.__END_AT IS NULL
  LEFT JOIN reprogramaciones reprogramacion ON reprogramacion.cita_id = cita.cita_id
  LEFT JOIN atenciones atencion ON atencion.cita_id = cita.cita_id
  LEFT JOIN cobros cobro ON cobro.cita_id = cita.cita_id
)
SELECT
  cita.*,
  especialidad.name AS especialidad,
  cita.es_cita_activa OR cita.es_cancelada OR cita.es_ausente OR cita.es_atendida AS es_citada
FROM citas_enriquecidas cita
LEFT JOIN silver.configuracion.clinical_specialties especialidad
  ON especialidad.id = cita.especialidad_id;

-- Un bloque vigente define la capacidad operativa. La duración por especialidad
-- proviene de la configuración disponible y el último tramo solo cuenta si cabe completo.
CREATE OR REFRESH MATERIALIZED VIEW gold.agendamiento_medico.capacidad_medica (
  bloque_id             INT       COMMENT 'Bloque de agenda activo del profesional',
  sede_id               INT       COMMENT 'Sede del bloque. Une con dim_sede',
  profesional_id        STRING    COMMENT 'Profesional del bloque. Une con dim_profesional',
  especialidad_id       INT       COMMENT 'Especialidad del bloque',
  especialidad          STRING    COMMENT 'Nombre de la especialidad del bloque',
  consultorio_id        INT       COMMENT 'Consultorio del bloque',
  turno_id              INT       COMMENT 'Turno del bloque',
  fecha_programada      DATE      COMMENT 'Día del bloque y del cupo',
  duracion_cupo_minutos INT       COMMENT 'Minutos de cada cupo según la especialidad',
  inicio_bloque         TIMESTAMP COMMENT 'Inicio del bloque en UTC',
  fin_bloque            TIMESTAMP COMMENT 'Fin del bloque en UTC',
  numero_cupos_bloque   INT       COMMENT 'Cupos completos que caben en el bloque',
  numero_cupo           INT       COMMENT 'Número del cupo dentro del bloque, desde 1',
  inicio_cupo           TIMESTAMP COMMENT 'Inicio del cupo en UTC',
  fin_cupo              TIMESTAMP COMMENT 'Fin del cupo en UTC',
  citas_ocupantes       BIGINT    COMMENT 'Citas activas que empiezan en este cupo',
  es_ocupado            BOOLEAN   COMMENT 'El cupo tiene al menos una cita activa',
  es_sobreocupado       BOOLEAN   COMMENT 'El cupo tiene más de una cita activa'
)
COMMENT 'Una fila por bloque activo y cupo completo, con ocupación por fecha y hora de inicio'
AS
WITH bloques AS (
  SELECT
    bloque.id AS bloque_id,
    bloque.branch_id AS sede_id,
    bloque.physician_user_id AS profesional_id,
    bloque.clinical_specialty_id AS especialidad_id,
    especialidad.name AS especialidad,
    bloque.clinical_office_id AS consultorio_id,
    bloque.clinical_shift_id AS turno_id,
    bloque.schedule_date AS fecha_programada,
    especialidad.avg_attention_time AS duracion_cupo_minutos,
    to_utc_timestamp(
      TRY_CAST(concat(bloque.schedule_date, ' ', bloque.start_time) AS TIMESTAMP), 'America/Lima'
    ) AS inicio_bloque,
    to_utc_timestamp(
      TRY_CAST(concat(bloque.schedule_date, ' ', bloque.end_time) AS TIMESTAMP), 'America/Lima'
    ) AS fin_bloque
  FROM silver.agendamiento_medico.physician_schedule_blocks bloque
  INNER JOIN silver.configuracion.clinical_specialties especialidad
    ON especialidad.id = bloque.clinical_specialty_id
  WHERE bloque.__END_AT IS NULL AND bloque.is_active AND especialidad.avg_attention_time > 0
),
capacidad AS (
  SELECT
    bloque.*,
    CAST(FLOOR(try_divide(
      timestampdiff(MICROSECOND, inicio_bloque, fin_bloque),
      CAST(duracion_cupo_minutos AS BIGINT) * 60000000
    )) AS INT) AS numero_cupos_bloque
  FROM bloques bloque
),
cupos_numerados AS (
  SELECT
    bloque.*,
    explode(
      CASE WHEN numero_cupos_bloque > 0 THEN sequence(1, numero_cupos_bloque)
           ELSE CAST(array() AS ARRAY<INT>) END
    ) AS numero_cupo
  FROM capacidad bloque
),
cupos AS (
  SELECT
    cupo.*,
    timestampadd(MINUTE, duracion_cupo_minutos * (numero_cupo - 1), inicio_bloque) AS inicio_cupo,
    timestampadd(MINUTE, duracion_cupo_minutos * numero_cupo, inicio_bloque) AS fin_cupo
  FROM cupos_numerados cupo
),
ocupacion AS (
  SELECT
    bloque_id,
    fecha_programada,
    inicio_programado,
    COUNT(*) AS citas_ocupantes
  FROM gold.agendamiento_medico.fact_citas
  WHERE es_cita_activa AND COALESCE(afiliacion_activa_actual, true)
  GROUP BY bloque_id, fecha_programada, inicio_programado
)
SELECT
  cupo.*,
  COALESCE(ocupacion.citas_ocupantes, 0) AS citas_ocupantes,
  COALESCE(ocupacion.citas_ocupantes, 0) > 0 AS es_ocupado,
  COALESCE(ocupacion.citas_ocupantes, 0) > 1 AS es_sobreocupado
FROM cupos cupo
LEFT JOIN ocupacion
  ON ocupacion.bloque_id = cupo.bloque_id
 AND ocupacion.fecha_programada = cupo.fecha_programada
 AND ocupacion.inicio_programado = cupo.inicio_cupo;
