-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.atenciones.encounter_files
USING DELTA
COMMENT 'encounter_files con su última foto completa y válida en Silver (SCD 1)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM atenciones_encounter_files_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`id`, dato.`clinical_attention_id`, dato.`file_path`, dato.`file_name`, dato.`file_type`, dato.`file_size`, dato.`created_at`, dato.`created_by`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM atenciones_encounter_files_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
