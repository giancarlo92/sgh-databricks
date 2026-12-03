-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.atenciones.diagnosis_rank
USING DELTA
COMMENT 'diagnosis_rank con su última foto completa y válida en Silver (SCD 1)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM atenciones_diagnosis_rank_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`diagnosis_rank_id`, dato.`diagnosis_rank_name`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM atenciones_diagnosis_rank_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
