-- SGH Configuraciones · branch
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `name`,
  `address`,
  `is_active`,
  `created_at`,
  `phone`,
  `phone_alt`,
  `email`,
  `city`,
  `region`,
  `country`,
  `letterhead_line`,
  `sort_order`,
  `updated_at`,
  `created_by`,
  `updated_by`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `name` STRING, `address` STRING, `is_active` STRING, `created_at` STRING, `phone` STRING, `phone_alt` STRING, `email` STRING, `city` STRING, `region` STRING, `country` STRING, `letterhead_line` STRING, `sort_order` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
