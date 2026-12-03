-- SGH Admisión · district
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `district_id`,
  `district_name`,
  `province_id`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`district_id` STRING, `district_name` STRING, `province_id` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
