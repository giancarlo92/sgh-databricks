-- SGH Atenciones · prescription_detail
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `prescription_id`,
  `pharmacy_product_id`,
  `medication_name`,
  `quantity`,
  `medication_route_id`,
  `frequency`,
  `duration`,
  `indications`,
  `is_external`,
  `dispensed_quantity`,
  `is_active`,
  `created_at`,
  `created_by`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `prescription_id` STRING, `pharmacy_product_id` STRING, `medication_name` STRING, `quantity` STRING, `medication_route_id` STRING, `frequency` STRING, `duration` STRING, `indications` STRING, `is_external` STRING, `dispensed_quantity` STRING, `is_active` STRING, `created_at` STRING, `created_by` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
