-- SGH Personal · profession
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `profession_id`,
  `profession_name`,
  `college_id`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`profession_id` STRING, `profession_name` STRING, `college_id` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
