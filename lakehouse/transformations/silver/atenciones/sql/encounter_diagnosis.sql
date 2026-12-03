-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.atenciones.encounter_diagnosis
USING DELTA
COMMENT 'encounter_diagnosis con su última foto completa y válida en Silver (SCD 1)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM atenciones_encounter_diagnosis_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`id`, dato.`encounter_id`, dato.`cie10_code`, dato.`eye`, dato.`diagnosis_type_id`, dato.`diagnosis_rank_id`, dato.`is_active`, dato.`created_at`, dato.`created_by`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM atenciones_encounter_diagnosis_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
