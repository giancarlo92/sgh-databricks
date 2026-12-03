-- SGH Farmacia · pharmacy_dispensation_sale
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `sale_code`,
  `sale_type_id`,
  `prescription_type_id`,
  `sale_status_id`,
  `pre_sale_id`,
  `pharmacy_id`,
  `affiliation_id`,
  `account_number`,
  `external_full_name`,
  `external_document`,
  `product_plan_id`,
  `prescriber_id`,
  `prescription_date`,
  `total`,
  `reference_movement_id`,
  `reference_voucher_id`,
  `observations`,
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
  schema => '`id` STRING, `sale_code` STRING, `sale_type_id` STRING, `prescription_type_id` STRING, `sale_status_id` STRING, `pre_sale_id` STRING, `pharmacy_id` STRING, `affiliation_id` STRING, `account_number` STRING, `external_full_name` STRING, `external_document` STRING, `product_plan_id` STRING, `prescriber_id` STRING, `prescription_date` STRING, `total` STRING, `reference_movement_id` STRING, `reference_voucher_id` STRING, `observations` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
