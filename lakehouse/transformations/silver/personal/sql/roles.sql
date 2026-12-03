-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.personal.roles
USING DELTA
COMMENT 'roles con su última foto completa y válida en Silver (foto operativa)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM personal_roles_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`id`, dato.`name`, dato.`description`, dato.`is_active`, dato.`created_at`, dato.`updated_at`, dato.`created_by`, dato.`updated_by`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM personal_roles_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
