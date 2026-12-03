-- SGH Agendamiento médico · appointments
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `affiliation_id`,
  `physician_schedule_block_id`,
  `appointment_date`,
  `start_time`,
  `end_time`,
  `is_active`,
  `created_at`,
  `updated_at`,
  `created_by`,
  `updated_by`,
  `appointment_status_id`,
  `no_show_reason`,
  `change_type`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `affiliation_id` STRING, `physician_schedule_block_id` STRING, `appointment_date` STRING, `start_time` STRING, `end_time` STRING, `is_active` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `appointment_status_id` STRING, `no_show_reason` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
