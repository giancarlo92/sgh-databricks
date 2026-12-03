-- SGH Centro Quirúrgico · surgery_record
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `surgery_record_number`,
  `surgery_schedule_id`,
  `surgery_date`,
  `start_time`,
  `end_time`,
  `operating_room_id`,
  `anesthesia_type_id`,
  `surgery_destination_id`,
  `is_reoperation`,
  `safe_surgery_checked`,
  `surgical_procedure`,
  `complications`,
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
  schema => '`id` STRING, `surgery_record_number` STRING, `surgery_schedule_id` STRING, `surgery_date` STRING, `start_time` STRING, `end_time` STRING, `operating_room_id` STRING, `anesthesia_type_id` STRING, `surgery_destination_id` STRING, `is_reoperation` STRING, `safe_surgery_checked` STRING, `surgical_procedure` STRING, `complications` STRING, `is_active` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
