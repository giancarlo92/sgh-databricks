-- SGH Personal · user_details
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `name`,
  `last_name`,
  `phone`,
  `rol_id`,
  `birthdate`,
  `profession_id`,
  `updated_at`,
  `is_active`,
  `cmp`,
  `rne`,
  `college_id`,
  `document_type_id`,
  `document`,
  `birth_date`,
  `department_id`,
  `province_id`,
  `district_id`,
  `address`,
  `signature_name`,
  `sex_id`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `name` STRING, `last_name` STRING, `phone` STRING, `rol_id` STRING, `birthdate` STRING, `profession_id` STRING, `updated_at` STRING, `is_active` STRING, `cmp` STRING, `rne` STRING, `college_id` STRING, `document_type_id` STRING, `document` STRING, `birth_date` STRING, `department_id` STRING, `province_id` STRING, `district_id` STRING, `address` STRING, `signature_name` STRING, `sex_id` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
