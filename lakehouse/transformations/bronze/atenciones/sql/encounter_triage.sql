-- SGH Atenciones · encounter_triage
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `encounter_id`,
  `systolic_pressure`,
  `diastolic_pressure`,
  `heart_rate`,
  `temperature`,
  `weight`,
  `height`,
  `notes`,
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
  schema => '`id` STRING, `encounter_id` STRING, `systolic_pressure` STRING, `diastolic_pressure` STRING, `heart_rate` STRING, `temperature` STRING, `weight` STRING, `height` STRING, `notes` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
