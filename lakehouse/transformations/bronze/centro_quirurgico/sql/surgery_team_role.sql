-- SGH Centro Quirúrgico · surgery_team_role
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `surgery_team_role_id`,
  `surgery_team_role_name`,
  `is_required`,
  `position`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`surgery_team_role_id` STRING, `surgery_team_role_name` STRING, `is_required` STRING, `position` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
