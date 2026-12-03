-- SGH Economía · payment_voucher_cancellation
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `payment_voucher_id`,
  `is_past_date`,
  `authorized_by`,
  `reason`,
  `products_returned`,
  `cancelled_at`,
  `cancelled_by`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `payment_voucher_id` STRING, `is_past_date` STRING, `authorized_by` STRING, `reason` STRING, `products_returned` STRING, `cancelled_at` STRING, `cancelled_by` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
