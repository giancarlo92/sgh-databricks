-- SGH Farmacia · frame_contract_detail
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `frame_contract_id`,
  `item`,
  `product_id`,
  `quantity`,
  `price`,
  `total`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `frame_contract_id` STRING, `item` STRING, `product_id` STRING, `quantity` STRING, `price` STRING, `total` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
