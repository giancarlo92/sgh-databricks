CREATE OR REPLACE TABLE silver.atenciones.historial_atenciones
USING DELTA
COMMENT 'Una fila por encuentro activo con sus participantes y marcas registradas'
AS
WITH diagnostico AS (
  SELECT encounter_id, cie10_code
  FROM encounter_diagnosis
  WHERE is_active AND diagnosis_rank_id = 1
  QUALIFY ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY id) = 1
)
SELECT encuentro.id AS encounter_id, atencion.id AS clinical_attention_id,
  atencion.affiliation_id, atencion.admission_date, atencion.admission_time, atencion.account_number,
  especialidad.name AS specialty_name, consultorio.name AS clinical_office_name,
  encuentro.physician_user_id,
  estado.encounter_status_id, estado.encounter_status_name,
  diagnostico.cie10_code AS principal_diagnosis_code, cie.description AS principal_diagnosis_name,
  encuentro.triage_at, encuentro.refraction_at, encuentro.attended_at,
  encuentro.snapshot_at, encuentro.ingest_run_id, encuentro.advertencias
FROM clinical_encounter AS encuentro
INNER JOIN clinical_attention AS atencion ON encuentro.clinical_attention_id = atencion.id
INNER JOIN encounter_status AS estado ON encuentro.encounter_status_id = estado.encounter_status_id
LEFT JOIN silver.configuracion.clinical_specialties AS especialidad
  ON atencion.clinical_specialty_id = especialidad.id
LEFT JOIN silver.configuracion.clinical_offices AS consultorio
  ON atencion.clinical_office_id = consultorio.id AND consultorio.__END_AT IS NULL
LEFT JOIN diagnostico ON diagnostico.encounter_id = encuentro.id
LEFT JOIN silver.configuracion.cie10_catalog AS cie ON diagnostico.cie10_code = cie.code
WHERE encuentro.is_active;
