-- Atenciones inventadas: triaje, refracción, consulta, diagnósticos, recetas y órdenes.
CREATE OR REPLACE TEMPORARY VIEW origen_clinical_attention AS
SELECT cita AS id, cita AS account_number, cita AS appointment_id, especialidad AS service_catalog_id, 1 AS financing_source_id,
  1 AS product_plan_id, paciente AS affiliation_id, fecha AS admission_date, substr(hora(comienza), 1, 5) AS admission_time,
  especialidad AS clinical_specialty_id, especialidad AS clinical_office_id, CAST(0 AS DECIMAL(10, 2)) AS total_exonerated,
  CAST(0 AS DECIMAL(10, 2)) AS total_insured, CAST(IF(pago, precio, 0) AS DECIMAL(10, 2)) AS total_paid,
  CAST(precio AS DECIMAL(10, 2)) AS total_to_pay, CASE WHEN cancelada THEN 4 WHEN pago THEN 2 ELSE 1 END AS payment_status_type_id,
  NOT cancelada AS is_active, lima(reserva, minuto_reserva) AS created_at, usuario(CAST(21 + cita % 4 AS INT)) AS created_by,
  IF(pago, lima(fecha, comienza - 20), NULL) AS updated_at
FROM g_citas;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_clinical_encounter AS
SELECT cita AS id, cita AS clinical_attention_id, estado AS encounter_status_id, IF(estado = 3, medico_id, NULL) AS physician_user_id,
  IF(sin_triaje, NULL, usuario(CAST(25 + cita % 4 AS INT))) AS triage_user_id, IF(sin_triaje, NULL, lima(fecha, minuto_triaje)) AS triage_at,
  IF(estado = 3, lima(fecha, minuto_consulta), NULL) AS attended_at,
  IF(con_refraccion OR estado = 4, lima(fecha, minuto_refraccion), NULL) AS refraction_at,
  IF(con_refraccion OR estado = 4, usuario(CAST(25 + cita % 4 AS INT)), NULL) AS optometer_user_id,
  lima(fecha, least(minuto_triaje, comienza - 10)) AS created_at,
  IF(estado = 3, lima(fecha, minuto_consulta), NULL) AS updated_at, medico_id AS created_by
FROM g_encuentros;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_diagnosis_rank AS
SELECT * FROM VALUES (1, 'Principal'), (2, 'Secundario') AS t(diagnosis_rank_id, diagnosis_rank_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_diagnosis_type AS
SELECT * FROM VALUES (1, 'Presuntivo'), (2, 'Definitivo'), (3, 'Repetitivo') AS t(diagnosis_type_id, diagnosis_type_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_encounter_status AS
SELECT * FROM VALUES (1, 'Pendiente'), (2, 'Triaje realizado'), (3, 'Atendido'), (4, 'Refracción')
  AS t(encounter_status_id, encounter_status_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_medication_route AS
SELECT * FROM VALUES (1, 'Oftálmica (tópica)'), (2, 'Oral') AS t(medication_route_id, medication_route_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_prescription_status AS
SELECT * FROM VALUES (1, 'No enviada'), (2, 'Pendiente en farmacia'), (3, 'Entrega parcial'), (4, 'Entregada'), (5, 'Anulada')
  AS t(prescription_status_id, prescription_status_name);

-- COMMAND ----------

-- El motivo combina una molestia, un ojo y un tiempo: sirve para probar la clasificación con IA.
CREATE OR REPLACE TEMPORARY VIEW origen_encounter_anamnesis AS
SELECT cita AS id, cita AS encounter_id,
  IF(azar(concat('sin motivo', clave)) < 0.03, NULL, concat(elegir(array('Vision borrosa de lejos', 'Vision borrosa de cerca',
    'Ojo rojo', 'Picazon y lagrimeo', 'Sensacion de arena', 'Dolor de ojo', 'Control de presion del ojo',
    'Cambio de lentes', 'Ve puntos negros', 'Carnosidad que molesta'), concat('molestia', clave)), ' en ',
    elegir(array('ojo derecho', 'ojo izquierdo', 'ambos ojos'), concat('cual ojo', clave)), ' desde hace ',
    elegir(array('dos dias', 'una semana', 'un mes', 'seis meses', 'un año'), concat('tiempo', clave)))) AS reason,
  'No refiere' AS ocular_surgery_laser, 'Sin otros sintomas' AS current_illness,
  elegir(array('Usa lentes', 'No usa lentes'), concat('lentes', clave)) AS lenses, 'No refiere' AS family_history,
  'Ninguna' AS ram, elegir(array('Si', 'No'), concat('gotas', clave)) AS uses_drops,
  lima(fecha, minuto_consulta) AS created_at, medico_id AS created_by
FROM g_encuentros WHERE estado = 3;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_encounter_diagnosis AS
SELECT cita * 10 + 1 AS id, cita AS encounter_id, diagnostico AS cie10_code, ojo AS eye,
  IF(azar(concat('tipo', clave)) < 0.7, 2, 1) AS diagnosis_type_id, 1 AS diagnosis_rank_id,
  lima(fecha, minuto_consulta) AS created_at, medico_id AS created_by
FROM g_encuentros WHERE estado = 3
UNION ALL
SELECT cita * 10 + 2, cita, IF(diagnostico = 'H04.1', 'H52.1', 'H04.1'), 'NA', 1, 2, lima(fecha, minuto_consulta), medico_id
FROM g_encuentros WHERE estado = 3 AND azar(concat('segundo', clave)) < 0.3;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_encounter_exam AS
SELECT cita * 10 + o.n AS id, cita AS encounter_id,
  -- Error a propósito: 3 de cada 1000 exámenes traen un ojo que no existe. Silver los aparta en cuarentena.
  IF(azar(concat('ojo malo', clave, '-', o.n)) < 0.003, 'XX', o.eye) AS eye,
  elegir(array('20/20', '20/25', '20/30', '20/40', '20/60', '20/100', '20/200'), concat('sc', clave, o.n)) AS uncorrected_va,
  elegir(array('20/20', '20/25', '20/30'), concat('cc', clave, o.n)) AS corrected_va,
  CAST(10 + CAST(azar(concat('presion', clave, o.n)) * 14 AS INT) AS STRING) AS iop,
  'Sin alteraciones' AS anterior_segment, lima(fecha, minuto_consulta) AS created_at, medico_id AS created_by
FROM g_encuentros LATERAL VIEW inline(array(named_struct('n', 1, 'eye', 'OD'), named_struct('n', 2, 'eye', 'OI'))) o
WHERE estado = 3;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_encounter_files AS
SELECT cita AS id, cita AS clinical_attention_id, concat('inventado/', cita, '.pdf') AS file_path, concat(cita, '.pdf') AS file_name,
  'application/pdf' AS file_type,
  20000 + CAST(azar(concat('peso', clave)) * 900000 AS INT) AS file_size,
  lima(fecha, minuto_consulta) AS created_at, medico_id AS created_by
FROM g_encuentros WHERE estado = 3 AND azar(concat('archivo', clave)) < 0.08;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_encounter_procedure AS
SELECT cita AS id, cita AS encounter_id, concat('X000', 1 + cita % 4) AS procedure_code, ojo AS eye, cita * 10 + 1 AS diagnosis_id,
  lima(fecha, minuto_consulta) AS created_at, medico_id AS created_by
FROM g_encuentros WHERE estado = 3 AND azar(concat('procedimiento', clave)) < 0.12;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_encounter_refraction AS
SELECT cita AS id, cita AS encounter_id, concat('R-', cita) AS refraction_number, '62' AS dip_total,
  elegir(array('Monofocal', 'Bifocal', 'Progresivo'), concat('lente', clave)) AS lens_recommendation,
  lima(fecha, minuto_refraccion) AS issued_at, lima(fecha, minuto_refraccion) AS created_at,
  usuario(CAST(25 + cita % 4 AS INT)) AS created_by
FROM g_encuentros WHERE con_refraccion OR estado = 4;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_encounter_refraction_detail AS
SELECT cita * 10 + o.n AS id, cita AS refraction_id, o.eye,
  CAST(ROUND((azar(concat('esfera', clave, o.n)) * 8 - 5) * 4) / 4 AS DECIMAL(5, 2)) AS sph,
  CAST(-ROUND(azar(concat('cilindro', clave, o.n)) * 8) / 4 AS DECIMAL(5, 2)) AS cyl,
  CAST(azar(concat('eje', clave, o.n)) * 180 AS INT) AS axis, CAST(31 AS DECIMAL(5, 2)) AS dip, '20/20' AS av_far,
  lima(fecha, minuto_refraccion) AS created_at, usuario(CAST(25 + cita % 4 AS INT)) AS created_by
FROM g_encuentros LATERAL VIEW inline(array(named_struct('n', 1, 'eye', 'OD'), named_struct('n', 2, 'eye', 'OI'))) o
WHERE con_refraccion OR estado = 4;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_encounter_triage AS
SELECT cita AS id, cita AS encounter_id, 100 + CAST(azar(concat('sistolica', clave)) * 50 AS INT) AS systolic_pressure,
  60 + CAST(azar(concat('diastolica', clave)) * 30 AS INT) AS diastolic_pressure,
  60 + CAST(azar(concat('pulso', clave)) * 40 AS INT) AS heart_rate,
  -- Vacío a propósito: 1 de cada 50 sin temperatura.
  IF(azar(concat('sin temperatura', clave)) < 0.02, NULL, CAST(36 + azar(concat('temperatura', clave)) AS DECIMAL(4, 1))) AS temperature,
  CAST(45 + azar(concat('peso', clave)) * 45 AS DECIMAL(5, 2)) AS weight,
  CAST(1.45 + azar(concat('talla', clave)) * 0.4 AS DECIMAL(4, 2)) AS height,
  lima(fecha, minuto_triaje) AS created_at, usuario(CAST(25 + cita % 4 AS INT)) AS created_by
FROM g_encuentros WHERE NOT sin_triaje;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_medical_order AS
SELECT cita AS id, cita AS encounter_id, lima(fecha, minuto_consulta) AS issued_at, lima(fecha, minuto_consulta) AS created_at,
  medico_id AS created_by
FROM g_encuentros WHERE estado = 3 AND azar(concat('orden medica', clave)) < 0.15;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_medical_order_detail AS
SELECT id, id AS medical_order_id, element_at(array(5, 7, 8, 9, 10), CAST(id % 5 AS INT) + 1) AS service_catalog_id, created_at, created_by
FROM origen_medical_order;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_prescription AS
SELECT r.cita AS id, r.cita AS encounter_id, IF(v.venta IS NULL, 2, 4) AS prescription_status_id,
  'Seguir las indicaciones del médico' AS general_indications, lima(r.fecha, r.minuto_consulta) AS issued_at,
  concat('RX-', r.cita) AS prescription_number, lima(r.fecha, r.minuto_consulta) AS created_at, r.medico_id AS created_by
FROM g_recetas AS r LEFT JOIN g_ventas AS v ON v.venta = r.cita;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_prescription_detail AS
SELECT r.linea AS id, r.cita AS prescription_id, r.producto AS pharmacy_product_id, p.nombre AS medication_name, r.cantidad AS quantity,
  1 AS medication_route_id, elegir(array('cada 6 horas', 'cada 8 horas', 'cada 12 horas'), concat('frecuencia', r.linea)) AS frequency,
  elegir(array('7 dias', '15 dias', '30 dias'), concat('duracion', r.linea)) AS duration, false AS is_external,
  IF(v.venta IS NULL, 0, r.cantidad) AS dispensed_quantity, lima(r.fecha, r.minuto_consulta) AS created_at, r.medico_id AS created_by
FROM g_recetas_lineas AS r JOIN g_productos AS p USING (producto) LEFT JOIN g_ventas AS v ON v.venta = r.cita;
