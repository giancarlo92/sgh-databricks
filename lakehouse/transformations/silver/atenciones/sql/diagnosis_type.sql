-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.atenciones.diagnosis_type
USING DELTA
COMMENT 'diagnosis_type con su última foto completa y válida en Silver (SCD 1)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM atenciones_diagnosis_type_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`diagnosis_type_id`, dato.`diagnosis_type_name`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM atenciones_diagnosis_type_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
