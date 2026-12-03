-- SGH Economía · payment_plan_installments
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `payment_voucher_id`,
  `installment_number`,
  `installment_amount`,
  `due_date`,
  `payment_date`,
  `payment_status_type_id`,
  `payment_type_id`,
  `observations`,
  `is_active`,
  `created_at`,
  `updated_at`,
  `created_by`,
  `updated_by`,
  `serie_number`,
  `voucher_number`,
  `voucher_code`,
  `cash_register_id`,
  `cash_register_management_id`,
  `change_type`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `payment_voucher_id` STRING, `installment_number` STRING, `installment_amount` STRING, `due_date` STRING, `payment_date` STRING, `payment_status_type_id` STRING, `payment_type_id` STRING, `observations` STRING, `is_active` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `serie_number` STRING, `voucher_number` STRING, `voucher_code` STRING, `cash_register_id` STRING, `cash_register_management_id` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
