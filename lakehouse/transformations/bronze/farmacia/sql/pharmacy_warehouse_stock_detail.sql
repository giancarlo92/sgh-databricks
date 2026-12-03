-- SGH Farmacia · pharmacy_warehouse_stock_detail
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `pharmacy_warehouse_id`,
  `product_id`,
  `quantity`,
  `lot`,
  `expiration_date`,
  `price`,
  `sanitary_registry`,
  `updated_at`,
  `change_type`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `pharmacy_warehouse_id` STRING, `product_id` STRING, `quantity` STRING, `lot` STRING, `expiration_date` STRING, `price` STRING, `sanitary_registry` STRING, `updated_at` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
