-- SGH Farmacia · pharmacy_dispensation_pre_sale_detail
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `pre_sale_id`,
  `item`,
  `product_id`,
  `quantity`,
  `price`,
  `total`,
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
  schema => '`id` STRING, `pre_sale_id` STRING, `item` STRING, `product_id` STRING, `quantity` STRING, `price` STRING, `total` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
