-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.configuracion.service_catalog
USING DELTA
COMMENT 'service_catalog con su última foto completa y válida en Silver (SCD 1)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM configuracion_service_catalog_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`id`, dato.`code`, dato.`name`, dato.`cost_center_id`, dato.`is_active`, dato.`created_at`, dato.`updated_at`, dato.`created_by`, dato.`updated_by`, dato.`is_surgical_procedure`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM configuracion_service_catalog_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
