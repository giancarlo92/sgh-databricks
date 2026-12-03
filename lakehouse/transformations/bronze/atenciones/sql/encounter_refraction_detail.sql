-- SGH Atenciones · encounter_refraction_detail
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `refraction_id`,
  `eye`,
  `sph`,
  `cyl`,
  `axis`,
  `add_power`,
  `dip`,
  `av_far`,
  `av_near`,
  `prism`,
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
  schema => '`id` STRING, `refraction_id` STRING, `eye` STRING, `sph` STRING, `cyl` STRING, `axis` STRING, `add_power` STRING, `dip` STRING, `av_far` STRING, `av_near` STRING, `prism` STRING, `is_active` STRING, `created_at` STRING, `created_by` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
