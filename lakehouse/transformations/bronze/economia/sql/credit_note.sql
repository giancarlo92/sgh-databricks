-- SGH Economía · credit_note
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `voucher_type_id`,
  `serie_number`,
  `credit_note_number`,
  `credit_note_code`,
  `payment_voucher_id`,
  `partial_return_id`,
  `cash_register_id`,
  `cash_register_management_id`,
  `reason_code`,
  `sub_total`,
  `discount`,
  `total`,
  `rounding`,
  `delivered_amount`,
  `payment_type_id`,
  `transaction_number`,
  `authorized_by`,
  `is_active`,
  `created_at`,
  `created_by`,
  `change_type`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `voucher_type_id` STRING, `serie_number` STRING, `credit_note_number` STRING, `credit_note_code` STRING, `payment_voucher_id` STRING, `partial_return_id` STRING, `cash_register_id` STRING, `cash_register_management_id` STRING, `reason_code` STRING, `sub_total` STRING, `discount` STRING, `total` STRING, `rounding` STRING, `delivered_amount` STRING, `payment_type_id` STRING, `transaction_number` STRING, `authorized_by` STRING, `is_active` STRING, `created_at` STRING, `created_by` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
