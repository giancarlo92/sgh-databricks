-- SGH Atenciones · encounter_anamnesis
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `encounter_id`,
  `reason`,
  `ocular_surgery_laser`,
  `current_illness`,
  `lenses`,
  `family_history`,
  `last_eye_exam`,
  `ram`,
  `uses_drops`,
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
  schema => '`id` STRING, `encounter_id` STRING, `reason` STRING, `ocular_surgery_laser` STRING, `current_illness` STRING, `lenses` STRING, `family_history` STRING, `last_eye_exam` STRING, `ram` STRING, `uses_drops` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
