-- SGH Farmacia · pharmacy_product
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `code`,
  `commercial_code`,
  `name`,
  `commercial_name`,
  `product_type_id`,
  `purchase_price`,
  `minimum_stock`,
  `denomination`,
  `concentration`,
  `presentation`,
  `pharmaceutical_form`,
  `cost_center_id`,
  `budget_item_id`,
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
  schema => '`id` STRING, `code` STRING, `commercial_code` STRING, `name` STRING, `commercial_name` STRING, `product_type_id` STRING, `purchase_price` STRING, `minimum_stock` STRING, `denomination` STRING, `concentration` STRING, `presentation` STRING, `pharmaceutical_form` STRING, `cost_center_id` STRING, `budget_item_id` STRING, `is_active` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
