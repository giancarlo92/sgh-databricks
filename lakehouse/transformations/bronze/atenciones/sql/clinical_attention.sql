-- SGH Atenciones · clinical_attention
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `account_number`,
  `appointment_id`,
  `service_catalog_id`,
  `financing_source_id`,
  `product_plan_id`,
  `affiliation_id`,
  `admission_date`,
  `admission_time`,
  `clinical_specialty_id`,
  `clinical_office_id`,
  `total_exonerated`,
  `total_insured`,
  `total_paid`,
  `total_to_pay`,
  `payment_status_type_id`,
  `is_active`,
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
  schema => '`id` STRING, `account_number` STRING, `appointment_id` STRING, `service_catalog_id` STRING, `financing_source_id` STRING, `product_plan_id` STRING, `affiliation_id` STRING, `admission_date` STRING, `admission_time` STRING, `clinical_specialty_id` STRING, `clinical_office_id` STRING, `total_exonerated` STRING, `total_insured` STRING, `total_paid` STRING, `total_to_pay` STRING, `payment_status_type_id` STRING, `is_active` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
