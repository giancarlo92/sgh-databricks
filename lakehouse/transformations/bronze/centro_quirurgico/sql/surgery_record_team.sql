-- SGH Centro Quirúrgico · surgery_record_team
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `surgery_record_id`,
  `surgery_team_role_id`,
  `user_id`,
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
  schema => '`id` STRING, `surgery_record_id` STRING, `surgery_team_role_id` STRING, `user_id` STRING, `created_at` STRING, `created_by` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
