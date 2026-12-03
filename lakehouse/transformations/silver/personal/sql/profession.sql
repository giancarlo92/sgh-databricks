-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.personal.profession
USING DELTA
COMMENT 'profession con su última foto completa y válida en Silver (SCD 1)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM personal_profession_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`profession_id`, dato.`profession_name`, dato.`college_id`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM personal_profession_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
