-- SGH Atenciones · clinical_encounter
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `clinical_attention_id`,
  `encounter_status_id`,
  `physician_user_id`,
  `resident_user_id`,
  `technologist_user_id`,
  `triage_user_id`,
  `triage_at`,
  `attended_at`,
  `observations`,
  `is_active`,
  `created_at`,
  `updated_at`,
  `created_by`,
  `updated_by`,
  `refraction_at`,
  `optometer_user_id`,
  `change_type`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `clinical_attention_id` STRING, `encounter_status_id` STRING, `physician_user_id` STRING, `resident_user_id` STRING, `technologist_user_id` STRING, `triage_user_id` STRING, `triage_at` STRING, `attended_at` STRING, `observations` STRING, `is_active` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `refraction_at` STRING, `optometer_user_id` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
