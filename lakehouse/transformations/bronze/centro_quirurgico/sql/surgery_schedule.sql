-- SGH Centro Quirúrgico · surgery_schedule
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `appointment_id`,
  `account_number`,
  `affiliation_id`,
  `branch_id`,
  `anesthesia_type_id`,
  `surgery_type_id`,
  `monitoring_type_id`,
  `operating_room_id`,
  `surgery_shift_id`,
  `surgeon_id`,
  `observations`,
  `surgery_status_id`,
  `is_active`,
  `created_at`,
  `updated_at`,
  `created_by`,
  `updated_by`,
  `change_type`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `appointment_id` STRING, `account_number` STRING, `affiliation_id` STRING, `branch_id` STRING, `anesthesia_type_id` STRING, `surgery_type_id` STRING, `monitoring_type_id` STRING, `operating_room_id` STRING, `surgery_shift_id` STRING, `surgeon_id` STRING, `observations` STRING, `surgery_status_id` STRING, `is_active` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
