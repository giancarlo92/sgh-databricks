-- SGH Atenciones · prescription
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `encounter_id`,
  `prescription_status_id`,
  `general_indications`,
  `issued_at`,
  `created_at`,
  `updated_at`,
  `created_by`,
  `updated_by`,
  `prescription_number`,
  `is_active`,
  `change_type`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `encounter_id` STRING, `prescription_status_id` STRING, `general_indications` STRING, `issued_at` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `prescription_number` STRING, `is_active` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
