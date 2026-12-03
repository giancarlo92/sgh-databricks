-- SGH Configuraciones · service_catalog_product_plan
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `service_catalog_id`,
  `product_plan_id`,
  `price`,
  `is_active`,
  `created_at`,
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
  schema => '`id` STRING, `service_catalog_id` STRING, `product_plan_id` STRING, `price` STRING, `is_active` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
