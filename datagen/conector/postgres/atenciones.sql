BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'UTC';
SET LOCAL statement_timeout = '15s';
SELECT json_build_object('snapshot_at', to_char(transaction_timestamp(), 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));

SELECT json_build_object('table', 'clinical_attention', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "account_number",
    "appointment_id",
    "service_catalog_id",
    "financing_source_id",
    "product_plan_id",
    "affiliation_id",
    "admission_date",
    "admission_time",
    "clinical_specialty_id",
    "clinical_office_id",
    "total_exonerated"::text AS "total_exonerated",
    "total_insured"::text AS "total_insured",
    "total_paid"::text AS "total_paid",
    "total_to_pay"::text AS "total_to_pay",
    "payment_status_type_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."clinical_attention"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'clinical_encounter', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "clinical_attention_id",
    "encounter_status_id",
    "physician_user_id",
    "resident_user_id",
    "technologist_user_id",
    "triage_user_id",
    "triage_at",
    "attended_at",
    "observations",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "refraction_at",
    "optometer_user_id"
  FROM sgh."clinical_encounter"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'diagnosis_rank', 'row', row_to_json(source))
FROM (
  SELECT
    "diagnosis_rank_id",
    "diagnosis_rank_name"
  FROM sgh."diagnosis_rank"
  ORDER BY "diagnosis_rank_id"
) AS source;

SELECT json_build_object('table', 'diagnosis_type', 'row', row_to_json(source))
FROM (
  SELECT
    "diagnosis_type_id",
    "diagnosis_type_name"
  FROM sgh."diagnosis_type"
  ORDER BY "diagnosis_type_id"
) AS source;

SELECT json_build_object('table', 'encounter_anamnesis', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "encounter_id",
    "reason",
    "ocular_surgery_laser",
    "current_illness",
    "lenses",
    "family_history",
    "last_eye_exam",
    "ram",
    "uses_drops",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."encounter_anamnesis"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'encounter_diagnosis', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "encounter_id",
    "cie10_code",
    "eye",
    "diagnosis_type_id",
    "diagnosis_rank_id",
    "is_active",
    "created_at",
    "created_by"
  FROM sgh."encounter_diagnosis"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'encounter_exam', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "encounter_id",
    "eye",
    "uncorrected_va",
    "corrected_va",
    "pinhole",
    "iop",
    "anterior_segment",
    "fundus",
    "optic_nerve",
    "specialty_fields",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."encounter_exam"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'encounter_files', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "clinical_attention_id",
    "file_path",
    "file_name",
    "file_type",
    "file_size",
    "created_at",
    "created_by"
  FROM sgh."encounter_files"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'encounter_procedure', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "encounter_id",
    "procedure_code",
    "eye",
    "diagnosis_id",
    "is_active",
    "created_at",
    "created_by"
  FROM sgh."encounter_procedure"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'encounter_refraction', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "encounter_id",
    "refraction_number",
    "spherical_equiv_od",
    "spherical_equiv_oi",
    "dip_total",
    "lens_recommendation",
    "observations",
    "issued_at",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "is_active"
  FROM sgh."encounter_refraction"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'encounter_refraction_detail', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "refraction_id",
    "eye",
    "sph"::text AS "sph",
    "cyl"::text AS "cyl",
    "axis",
    "add_power"::text AS "add_power",
    "dip"::text AS "dip",
    "av_far",
    "av_near",
    "prism",
    "is_active",
    "created_at",
    "created_by"
  FROM sgh."encounter_refraction_detail"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'encounter_status', 'row', row_to_json(source))
FROM (
  SELECT
    "encounter_status_id",
    "encounter_status_name"
  FROM sgh."encounter_status"
  ORDER BY "encounter_status_id"
) AS source;

SELECT json_build_object('table', 'encounter_triage', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "encounter_id",
    "systolic_pressure",
    "diastolic_pressure",
    "heart_rate",
    "temperature"::text AS "temperature",
    "weight"::text AS "weight",
    "height"::text AS "height",
    "notes",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."encounter_triage"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'medical_order', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "encounter_id",
    "issued_at",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "is_active"
  FROM sgh."medical_order"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'medical_order_detail', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "medical_order_id",
    "service_catalog_id",
    "is_active",
    "created_at",
    "created_by"
  FROM sgh."medical_order_detail"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'medication_route', 'row', row_to_json(source))
FROM (
  SELECT
    "medication_route_id",
    "medication_route_name"
  FROM sgh."medication_route"
  ORDER BY "medication_route_id"
) AS source;

SELECT json_build_object('table', 'prescription', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "encounter_id",
    "prescription_status_id",
    "general_indications",
    "issued_at",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "prescription_number",
    "is_active"
  FROM sgh."prescription"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'prescription_detail', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "prescription_id",
    "pharmacy_product_id",
    "medication_name",
    "quantity",
    "medication_route_id",
    "frequency",
    "duration",
    "indications",
    "is_external",
    "dispensed_quantity",
    "is_active",
    "created_at",
    "created_by"
  FROM sgh."prescription_detail"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'prescription_status', 'row', row_to_json(source))
FROM (
  SELECT
    "prescription_status_id",
    "prescription_status_name"
  FROM sgh."prescription_status"
  ORDER BY "prescription_status_id"
) AS source;

COMMIT;
