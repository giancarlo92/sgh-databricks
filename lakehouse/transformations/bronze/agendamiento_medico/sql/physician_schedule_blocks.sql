-- SGH Agendamiento médico · physician_schedule_blocks
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `physician_user_id`,
  `schedule_date`,
  `start_time`,
  `end_time`,
  `clinical_shift_id`,
  `clinical_specialty_id`,
  `clinical_office_id`,
  `is_active`,
  `created_at`,
  `updated_at`,
  `created_by`,
  `updated_by`,
  `branch_id`,
  `change_type`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `physician_user_id` STRING, `schedule_date` STRING, `start_time` STRING, `end_time` STRING, `clinical_shift_id` STRING, `clinical_specialty_id` STRING, `clinical_office_id` STRING, `is_active` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `branch_id` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
