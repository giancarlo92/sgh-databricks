-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.centro_quirurgico.surgery_team_role
USING DELTA
COMMENT 'surgery_team_role con su última foto completa y válida en Silver (SCD 1)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM cirugia_surgery_team_role_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`surgery_team_role_id`, dato.`surgery_team_role_name`, dato.`is_required`, dato.`position`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM cirugia_surgery_team_role_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
