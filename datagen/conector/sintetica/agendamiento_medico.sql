-- Agenda inventada: horarios, citas y reprogramaciones.
CREATE OR REPLACE TEMPORARY VIEW origen_appointment_status AS
SELECT * FROM VALUES (1, 'reserved', 'Reservada'), (2, 'canceled', 'Cancelada'), (3, 'completed', 'Completada'),
  (4, 'no-show', 'No Asistio'), (5, 'rescheduled', 'Reprogramada') AS t(id, code, name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_physician_schedule_blocks AS
SELECT bloque AS id, medico_id AS physician_user_id, fecha AS schedule_date, hora(inicio) AS start_time,
  hora(inicio + 240) AS end_time, IF(inicio = 540, 1, 2) AS clinical_shift_id, especialidad AS clinical_specialty_id,
  especialidad AS clinical_office_id, sede AS branch_id, lima(publicado, 600) AS created_at, usuario(33) AS created_by
FROM g_bloques;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_appointments AS
SELECT cita AS id, paciente AS affiliation_id, bloque AS physician_schedule_block_id, fecha AS appointment_date,
  hora(comienza) AS start_time, hora(comienza + minutos) AS end_time,
  CASE WHEN cancelada THEN 2 WHEN reprogramada THEN 5 ELSE 1 END AS appointment_status_id,
  NOT cancelada AS is_active, lima(reserva, minuto_reserva) AS created_at,
  CASE WHEN cancelada THEN greatest(lima(dia_cancelacion, 700), lima(reserva, minuto_reserva + 5))
    WHEN reprogramada THEN lima(reserva, minuto_reserva + 30) END AS updated_at,
  usuario(CAST(21 + cita % 4 AS INT)) AS created_by,
  IF(cancelada OR reprogramada, usuario(CAST(21 + cita % 4 AS INT)), NULL) AS updated_by
FROM g_citas;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_appointment_reschedules AS
SELECT cita AS id, cita AS appointment_id, cita AS account_number,
  date_add(reserva, 1) AS old_appointment_date, fecha AS new_appointment_date,
  lima(reserva, minuto_reserva + 30) AS created_at, usuario(CAST(21 + cita % 4 AS INT)) AS created_by
FROM g_citas WHERE reprogramada;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_recurring_fixed_holidays AS
SELECT * FROM VALUES (1, 1, 1, 'Año Nuevo'), (2, 5, 1, 'Día del Trabajo'), (6, 7, 28, 'Fiestas Patrias'),
  (7, 7, 29, 'Fiestas Patrias'), (9, 8, 30, 'Santa Rosa de Lima'), (10, 10, 8, 'Combate de Angamos'),
  (11, 11, 1, 'Día de Todos los Santos'), (12, 12, 8, 'Inmaculada Concepción'), (14, 12, 25, 'Navidad')
  AS t(id, month, day, name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_specific_year_holidays AS
SELECT 1 AS id, make_date(year(desde), 12, 26) AS date, 'Puente de fin de año' AS name, 'feriado' AS type FROM g_parametros;
