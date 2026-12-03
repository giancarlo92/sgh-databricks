-- SGH Atenciones · encounter_procedure
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `encounter_id`,
  `procedure_code`,
  `eye`,
  `diagnosis_id`,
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
  schema => '`id` STRING, `encounter_id` STRING, `procedure_code` STRING, `eye` STRING, `diagnosis_id` STRING, `is_active` STRING, `created_at` STRING, `created_by` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
