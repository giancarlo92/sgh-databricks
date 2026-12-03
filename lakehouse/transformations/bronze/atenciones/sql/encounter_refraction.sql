-- SGH Atenciones · encounter_refraction
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `encounter_id`,
  `refraction_number`,
  `spherical_equiv_od`,
  `spherical_equiv_oi`,
  `dip_total`,
  `lens_recommendation`,
  `observations`,
  `issued_at`,
  `created_at`,
  `updated_at`,
  `created_by`,
  `updated_by`,
  `is_active`,
  `change_type`,
  `ingest_run_id`,
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '`id` STRING, `encounter_id` STRING, `refraction_number` STRING, `spherical_equiv_od` STRING, `spherical_equiv_oi` STRING, `dip_total` STRING, `lens_recommendation` STRING, `observations` STRING, `issued_at` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `is_active` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
