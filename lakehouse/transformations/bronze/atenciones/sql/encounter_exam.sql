-- SGH Atenciones · encounter_exam
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
  `id`,
  `encounter_id`,
  `eye`,
  `uncorrected_va`,
  `corrected_va`,
  `pinhole`,
  `iop`,
  `anterior_segment`,
  `fundus`,
  `optic_nerve`,
  `specialty_fields`,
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
  schema => '`id` STRING, `encounter_id` STRING, `eye` STRING, `uncorrected_va` STRING, `corrected_va` STRING, `pinhole` STRING, `iop` STRING, `anterior_segment` STRING, `fundus` STRING, `optic_nerve` STRING, `specialty_fields` STRING, `created_at` STRING, `updated_at` STRING, `created_by` STRING, `updated_by` STRING, `change_type` STRING, `ingest_run_id` STRING, `_rescued_data` STRING',
  rescuedDataColumn => '_rescued_data'
);
