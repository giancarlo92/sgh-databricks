-- Centro quirúrgico inventado: cada cita de cirugía tiene su programación; según el resultado, su parte o su suspensión.
-- Estado de la programación: 1 programada, 2 realizada, 3 suspendida.
CREATE OR REPLACE TEMPORARY VIEW g_cirugias AS
SELECT *, CASE WHEN NOT paso THEN 1 WHEN vino THEN 2 ELSE 3 END AS estado_cirugia,
  elegir(array('OD', 'OI'), concat('ojo', clave)) AS ojo, azar(concat('cual cirugia', clave)) < 0.7 AS es_catarata,
  540 + (cupo - 1) * 40 AS empieza, 20 + CAST(azar(concat('dura', clave)) * 30 AS INT) AS dura
FROM g_citas WHERE tipo = 'cirugia' AND NOT cancelada;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_anesthesia_type AS
SELECT * FROM VALUES (1, 'General'), (2, 'Local'), (3, 'Tópica'), (4, 'Sedación') AS t(anesthesia_type_id, anesthesia_type_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_operating_room AS
SELECT sede AS id, sede AS branch_id, concat('Q', sede) AS code, concat('QUIROFANO ', sede) AS name FROM g_sedes;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_destination AS
SELECT * FROM VALUES (1, 'Alta'), (2, 'Recuperación') AS t(surgery_destination_id, surgery_destination_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_monitoring_type AS
SELECT * FROM VALUES (1, 'Sí'), (2, 'No') AS t(monitoring_type_id, monitoring_type_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_shift AS
SELECT * FROM VALUES (1, 'Mañana'), (2, 'Tarde') AS t(surgery_shift_id, surgery_shift_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_type AS
SELECT * FROM VALUES (1, 'Mayor'), (2, 'Menor') AS t(surgery_type_id, surgery_type_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_team_role AS
SELECT * FROM VALUES (1, 'Cirujano principal', true, 1), (2, 'Anestesiólogo', false, 2), (5, 'Instrumentista', false, 5)
  AS t(surgery_team_role_id, surgery_team_role_name, is_required, position);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_suspension_group AS
SELECT * FROM VALUES (1, 'Paciente', 1), (2, 'Programación Quirúrgica', 2) AS t(id, name, position);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_suspension_reason AS
SELECT * FROM VALUES (1, 1, 'No desea operarse', 1), (2, 1, 'No se presentó', 2), (3, 2, 'Exámenes incompletos', 1)
  AS t(id, group_id, name, position);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_schedule AS
SELECT cita AS id, cita AS appointment_id, cita AS account_number, paciente AS affiliation_id, sede AS branch_id,
  IF(es_catarata, 3, 2) AS anesthesia_type_id, IF(es_catarata, 1, 2) AS surgery_type_id, 1 AS monitoring_type_id,
  sede AS operating_room_id, 1 AS surgery_shift_id, medico_id AS surgeon_id, estado_cirugia AS surgery_status_id,
  lima(reserva, minuto_reserva + 5) AS created_at, IF(paso, lima(fecha, empieza + dura), NULL) AS updated_at,
  usuario(CAST(21 + cita % 4 AS INT)) AS created_by
FROM g_cirugias;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_schedule_eye AS
SELECT cita AS id, cita AS surgery_schedule_id, ojo AS eye, IF(es_catarata, 'H25.9', 'H11.0') AS diagnosis_code,
  lima(reserva, minuto_reserva + 5) AS created_at FROM g_cirugias;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_schedule_eye_procedure AS
SELECT cita AS id, cita AS surgery_schedule_eye_id, IF(es_catarata, 11, 12) AS service_catalog_id, 1 AS item,
  lima(reserva, minuto_reserva + 5) AS created_at FROM g_cirugias;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_record AS
SELECT cita AS id, concat('PQ-', cita) AS surgery_record_number, cita AS surgery_schedule_id, fecha AS surgery_date,
  hora(empieza) AS start_time,
  -- Error a propósito: 1 de cada 100 partes termina antes de empezar. Silver lo aparta en cuarentena.
  hora(IF(azar(concat('hora mala', clave)) < 0.01, empieza - 5, empieza + dura)) AS end_time,
  sede AS operating_room_id, IF(es_catarata, 3, 2) AS anesthesia_type_id, 1 AS surgery_destination_id,
  azar(concat('reoperacion', clave)) < 0.02 AS is_reoperation, true AS safe_surgery_checked,
  IF(es_catarata, 'CIRUGIA DE CATARATA', 'CIRUGIA DE PTERIGION') AS surgical_procedure,
  lima(fecha, empieza + dura + 10) AS created_at, medico_id AS created_by
FROM g_cirugias WHERE estado_cirugia = 2;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_record_eye AS
SELECT cita AS id, cita AS surgery_record_id, ojo AS eye, lima(fecha, empieza + dura + 10) AS created_at
FROM g_cirugias WHERE estado_cirugia = 2;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_record_eye_diagnosis AS
SELECT cita AS id, cita AS surgery_record_eye_id, IF(es_catarata, 'H25.9', 'H11.0') AS diagnosis_code, 1 AS item,
  lima(fecha, empieza + dura + 10) AS created_at FROM g_cirugias WHERE estado_cirugia = 2;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_record_eye_procedure AS
SELECT cita AS id, cita AS surgery_record_eye_id, IF(es_catarata, 11, 12) AS service_catalog_id, 1 AS item,
  lima(fecha, empieza + dura + 10) AS created_at FROM g_cirugias WHERE estado_cirugia = 2;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_record_team AS
SELECT cita * 10 + r.rol AS id, cita AS surgery_record_id, r.rol AS surgery_team_role_id,
  IF(r.rol = 1, medico_id, usuario(CAST(25 + cita % 4 AS INT))) AS user_id, lima(fecha, empieza + dura + 10) AS created_at
FROM g_cirugias LATERAL VIEW explode(array(1, 5)) r AS rol WHERE estado_cirugia = 2;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_suspension AS
SELECT cita AS id, cita AS surgery_schedule_id, medico_id AS indicated_by, 'Suspensión inventada' AS observations,
  fecha AS suspended_at, concat('SU-', cita) AS suspension_number, lima(fecha, empieza) AS created_at, medico_id AS created_by
FROM g_cirugias WHERE estado_cirugia = 3;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_surgery_suspension_detail AS
SELECT cita AS id, cita AS suspension_id, 1 + CAST(cita % 3 AS INT) AS suspension_reason_id, IF(cita % 3 = 2, 2, 1) AS group_id
FROM g_cirugias WHERE estado_cirugia = 3;
