-- Máscaras de gold.seguridad (job SGH - Seguridad): la tabla pertenece al pipeline, así que se declaran aquí.
CREATE OR REFRESH MATERIALIZED VIEW gold.centro_quirurgico.cirugias_programadas (
  programacion_id            INT COMMENT 'Identificador de la programación quirúrgica',
  cita_id                    INT COMMENT 'Cita de la cirugía',
  fecha_programada           DATE COMMENT 'Día de la cita de la cirugía. Fecha para contar programadas',
  afiliacion_id              INT COMMENT 'Paciente (afiliación)',
  cuenta_id                  INT COMMENT 'Cuenta de cobro',
  sede_id                    INT COMMENT 'Sede de la programación. Une con dim_sede',
  cirujano_id                STRING COMMENT 'Cirujano. Une con dim_profesional',
  sala_id                    INT COMMENT 'Sala de operaciones',
  anestesia_id               INT COMMENT 'Tipo de anestesia',
  tipo_cirugia_id            INT COMMENT 'Tipo de cirugía',
  monitoreo_id               INT COMMENT 'Tipo de monitoreo',
  turno_id                   INT COMMENT 'Turno quirúrgico',
  estado_programacion_id     SMALLINT COMMENT 'Estado de la programación en SGH',
  activo                     BOOLEAN COMMENT 'La programación sigue activa',
  programacion_registrada_at TIMESTAMP COMMENT 'Instante UTC en que se registró',
  partes_activos             BIGINT COMMENT 'Partes quirúrgicos activos de la programación',
  tiene_parte_realizado      BOOLEAN COMMENT 'La cirugía se realizó: tiene un parte activo',
  suspensiones_activas       BIGINT COMMENT 'Suspensiones activas de la programación',
  ojos_programados           ARRAY<STRUCT<ojo_id:int,ojo:string,diagnostico_codigo:string>> COMMENT 'Ojos a operar con su diagnóstico. Categoría CIE-10 u oculto según el rol' MASK gold.seguridad.mascara_ojos_programados,
  procedimientos_programados ARRAY<STRUCT<detalle_id:int,ojo_id:int,ojo:string,servicio_id:int,orden:smallint>> COMMENT 'Procedimientos programados por ojo'
)
COMMENT 'Una fila por programación con la fecha de cita y el resultado de esa cohorte'
AS
WITH partes AS (
  SELECT surgery_schedule_id, COUNT_IF(is_active IS TRUE) AS partes_activos
  FROM silver.centro_quirurgico.surgery_record
  GROUP BY surgery_schedule_id
),
suspensiones AS (
  SELECT surgery_schedule_id, COUNT_IF(is_active IS TRUE) AS suspensiones_activas
  FROM silver.centro_quirurgico.surgery_suspension
  GROUP BY surgery_schedule_id
),
ojos AS (
  SELECT surgery_schedule_id, sort_array(collect_list(named_struct(
           'ojo_id', id, 'ojo', eye, 'diagnostico_codigo', diagnosis_code
         ))) AS ojos_programados
  FROM silver.centro_quirurgico.surgery_schedule_eye
  GROUP BY surgery_schedule_id
),
procedimientos AS (
  SELECT o.surgery_schedule_id, sort_array(collect_list(named_struct(
           'detalle_id', p.id, 'ojo_id', o.id, 'ojo', o.eye,
           'servicio_id', p.service_catalog_id, 'orden', p.item
         ))) AS procedimientos_programados
  FROM silver.centro_quirurgico.surgery_schedule_eye o
  JOIN silver.centro_quirurgico.surgery_schedule_eye_procedure p ON p.surgery_schedule_eye_id = o.id
  GROUP BY o.surgery_schedule_id
)
SELECT p.id AS programacion_id, p.appointment_id AS cita_id, c.appointment_date AS fecha_programada,
       p.affiliation_id AS afiliacion_id, p.account_number AS cuenta_id,
       p.branch_id AS sede_id, p.surgeon_id AS cirujano_id, p.operating_room_id AS sala_id,
       p.anesthesia_type_id AS anestesia_id, p.surgery_type_id AS tipo_cirugia_id,
       p.monitoring_type_id AS monitoreo_id, p.surgery_shift_id AS turno_id,
       p.surgery_status_id AS estado_programacion_id, p.is_active AS activo,
       p.created_at AS programacion_registrada_at,
       COALESCE(r.partes_activos, 0) AS partes_activos,
       COALESCE(r.partes_activos, 0) > 0 AS tiene_parte_realizado,
       COALESCE(s.suspensiones_activas, 0) AS suspensiones_activas,
       COALESCE(o.ojos_programados, array()) AS ojos_programados,
       COALESCE(q.procedimientos_programados, array()) AS procedimientos_programados
FROM silver.centro_quirurgico.surgery_schedule p
LEFT JOIN silver.agendamiento_medico.appointments c ON c.id = p.appointment_id
LEFT JOIN partes r ON r.surgery_schedule_id = p.id
LEFT JOIN suspensiones s ON s.surgery_schedule_id = p.id
LEFT JOIN ojos o ON o.surgery_schedule_id = p.id
LEFT JOIN procedimientos q ON q.surgery_schedule_id = p.id;

-- Máscaras de gold.seguridad (job SGH - Seguridad): la tabla pertenece al pipeline, así que se declaran aquí.
CREATE OR REFRESH MATERIALIZED VIEW gold.centro_quirurgico.cirugias_realizadas (
  parte_id                  INT COMMENT 'Identificador del parte quirúrgico (cirugía realizada)',
  programacion_id           INT COMMENT 'Programación de la que viene',
  cita_id                   INT COMMENT 'Cita de la programación',
  fecha_programada          DATE COMMENT 'Día programado en la cita',
  fecha_realizada           DATE COMMENT 'Día en que se operó según el parte. Fecha para contar cirugías realizadas',
  sede_id                   INT COMMENT 'Sede de la programación. Une con dim_sede',
  cirujano_id               STRING COMMENT 'Cirujano. Une con dim_profesional',
  afiliacion_id             INT COMMENT 'Paciente (afiliación)',
  sala_id                   INT COMMENT 'Sala de operaciones',
  anestesia_id              INT COMMENT 'Tipo de anestesia',
  destino_id                SMALLINT COMMENT 'Destino del paciente después de la cirugía',
  es_reoperacion            BOOLEAN COMMENT 'Es una reoperación',
  cirugia_segura_verificada BOOLEAN COMMENT 'Se verificó la lista de cirugía segura',
  activo                    BOOLEAN COMMENT 'El parte sigue activo',
  inicio_local              TIMESTAMP_NTZ COMMENT 'Hora de inicio en hora de Lima',
  fin_local                 TIMESTAMP_NTZ COMMENT 'Hora de fin en hora de Lima',
  duracion_minutos          DECIMAL(12,2) COMMENT 'Minutos de la cirugía si las horas son válidas',
  estado_duracion           STRING COMMENT 'valida, horas_incompletas u horas_invertidas',
  ojos_operados             ARRAY<STRUCT<ojo_id:int,ojo:string>> COMMENT 'Ojos operados',
  diagnosticos              ARRAY<STRUCT<detalle_id:int,ojo_id:int,ojo:string,diagnostico_codigo:string,orden:smallint>> COMMENT 'Diagnósticos por ojo. Categoría CIE-10 u oculto según el rol' MASK gold.seguridad.mascara_diagnosticos_cirugia,
  procedimientos_realizados ARRAY<STRUCT<detalle_id:int,ojo_id:int,ojo:string,servicio_id:int,orden:smallint>> COMMENT 'Procedimientos realizados por ojo',
  equipo                    ARRAY<STRUCT<asignacion_id:int,integrante_id:string,rol_id:smallint,rol:string>> COMMENT 'Integrantes del equipo quirúrgico con su rol'
)
COMMENT 'Una fila por parte. La fecha realizada pertenece al parte y la fecha programada a la cita'
TBLPROPERTIES ('delta.feature.timestampNtz' = 'supported')
AS
WITH partes AS (
  SELECT *,
         TRY_CAST(concat(CAST(surgery_date AS STRING), ' ', start_time) AS TIMESTAMP_NTZ) AS inicio_local,
         TRY_CAST(concat(CAST(surgery_date AS STRING), ' ', end_time) AS TIMESTAMP_NTZ) AS fin_local
  FROM silver.centro_quirurgico.surgery_record
),
ojos AS (
  SELECT surgery_record_id, sort_array(collect_list(named_struct(
           'ojo_id', id, 'ojo', eye
         ))) AS ojos_operados
  FROM silver.centro_quirurgico.surgery_record_eye
  GROUP BY surgery_record_id
),
diagnosticos AS (
  SELECT o.surgery_record_id, sort_array(collect_list(named_struct(
           'detalle_id', d.id, 'ojo_id', o.id, 'ojo', o.eye,
           'diagnostico_codigo', d.diagnosis_code, 'orden', d.item
         ))) AS diagnosticos
  FROM silver.centro_quirurgico.surgery_record_eye o
  JOIN silver.centro_quirurgico.surgery_record_eye_diagnosis d ON d.surgery_record_eye_id = o.id
  GROUP BY o.surgery_record_id
),
procedimientos AS (
  SELECT o.surgery_record_id, sort_array(collect_list(named_struct(
           'detalle_id', p.id, 'ojo_id', o.id, 'ojo', o.eye,
           'servicio_id', p.service_catalog_id, 'orden', p.item
         ))) AS procedimientos_realizados
  FROM silver.centro_quirurgico.surgery_record_eye o
  JOIN silver.centro_quirurgico.surgery_record_eye_procedure p ON p.surgery_record_eye_id = o.id
  GROUP BY o.surgery_record_id
),
equipo AS (
  SELECT e.surgery_record_id, sort_array(collect_list(named_struct(
           'asignacion_id', e.id, 'integrante_id', e.user_id,
           'rol_id', e.surgery_team_role_id, 'rol', r.surgery_team_role_name
         ))) AS equipo
  FROM silver.centro_quirurgico.surgery_record_team e
  LEFT JOIN silver.centro_quirurgico.surgery_team_role r ON r.surgery_team_role_id = e.surgery_team_role_id
  GROUP BY e.surgery_record_id
)
SELECT r.id AS parte_id, r.surgery_schedule_id AS programacion_id,
       p.cita_id, p.fecha_programada, r.surgery_date AS fecha_realizada,
       p.sede_id, p.cirujano_id, p.afiliacion_id, r.operating_room_id AS sala_id,
       r.anesthesia_type_id AS anestesia_id, r.surgery_destination_id AS destino_id,
       r.is_reoperation AS es_reoperacion, r.safe_surgery_checked AS cirugia_segura_verificada,
       r.is_active AS activo, r.inicio_local, r.fin_local,
       CASE WHEN r.fin_local >= r.inicio_local
            THEN CAST(timestampdiff(SECOND, r.inicio_local, r.fin_local) / 60.0 AS DECIMAL(12, 2))
       END AS duracion_minutos,
       CASE
         WHEN r.inicio_local IS NULL OR r.fin_local IS NULL THEN 'horas_incompletas'
         WHEN r.fin_local < r.inicio_local THEN 'horas_invertidas'
         ELSE 'valida'
       END AS estado_duracion,
       COALESCE(o.ojos_operados, array()) AS ojos_operados,
       COALESCE(d.diagnosticos, array()) AS diagnosticos,
       COALESCE(q.procedimientos_realizados, array()) AS procedimientos_realizados,
       COALESCE(e.equipo, array()) AS equipo
FROM partes r
LEFT JOIN gold.centro_quirurgico.cirugias_programadas p ON p.programacion_id = r.surgery_schedule_id
LEFT JOIN ojos o ON o.surgery_record_id = r.id
LEFT JOIN diagnosticos d ON d.surgery_record_id = r.id
LEFT JOIN procedimientos q ON q.surgery_record_id = r.id
LEFT JOIN equipo e ON e.surgery_record_id = r.id;

CREATE OR REFRESH MATERIALIZED VIEW gold.centro_quirurgico.suspensiones (
  suspension_id    INT                                                                                      COMMENT 'Identificador de la suspensión',
  programacion_id  INT                                                                                      COMMENT 'Programación suspendida',
  cita_id          INT                                                                                      COMMENT 'Cita de la programación',
  fecha_programada DATE                                                                                     COMMENT 'Día programado de la cirugía',
  sede_id          INT                                                                                      COMMENT 'Sede de la programación. Une con dim_sede',
  cirujano_id      STRING                                                                                   COMMENT 'Cirujano. Une con dim_profesional',
  fecha_suspendida DATE                                                                                     COMMENT 'Fecha en que se registró la suspensión',
  indicada_por_id  STRING                                                                                   COMMENT 'Quién indicó la suspensión',
  activo           BOOLEAN                                                                                  COMMENT 'La suspensión sigue activa',
  motivos          ARRAY<STRUCT<detalle_id:INT,motivo_id:INT,motivo:STRING,grupo_id:SMALLINT,grupo:STRING>> COMMENT 'Motivos de la suspensión con su grupo'
)
COMMENT 'Una fila por suspensión con la fecha registrada, su programación y sus motivos'
AS
WITH motivos AS (
  SELECT d.suspension_id, sort_array(collect_list(named_struct(
           'detalle_id', d.id, 'motivo_id', d.suspension_reason_id, 'motivo', m.name,
           'grupo_id', COALESCE(d.group_id, m.group_id), 'grupo', g.name
         ))) AS motivos
  FROM silver.centro_quirurgico.surgery_suspension_detail d
  LEFT JOIN silver.centro_quirurgico.surgery_suspension_reason m ON m.id = d.suspension_reason_id
  LEFT JOIN silver.centro_quirurgico.surgery_suspension_group g ON g.id = COALESCE(d.group_id, m.group_id)
  GROUP BY d.suspension_id
)
SELECT s.id AS suspension_id, s.surgery_schedule_id AS programacion_id,
       p.cita_id, p.fecha_programada, p.sede_id, p.cirujano_id,
       s.suspended_at AS fecha_suspendida, s.indicated_by AS indicada_por_id,
       s.is_active AS activo, COALESCE(m.motivos, array()) AS motivos
FROM silver.centro_quirurgico.surgery_suspension s
LEFT JOIN gold.centro_quirurgico.cirugias_programadas p ON p.programacion_id = s.surgery_schedule_id
LEFT JOIN motivos m ON m.suspension_id = s.id;
