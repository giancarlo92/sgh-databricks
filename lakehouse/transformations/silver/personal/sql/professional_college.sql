-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.personal.professional_college
USING DELTA
COMMENT 'professional_college con su última foto completa y válida en Silver (SCD 1)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM personal_professional_college_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`college_id`, dato.`college_name`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM personal_professional_college_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
