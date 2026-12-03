-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.economia.cash_in_out_concept
USING DELTA
COMMENT 'cash_in_out_concept con su última foto completa y válida en Silver (SCD 1)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM economia_cash_in_out_concept_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`id`, dato.`code`, dato.`name`, dato.`is_active`, dato.`created_at`, dato.`updated_at`, dato.`created_by`, dato.`updated_by`, dato.`in_out_type_id`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM economia_cash_in_out_concept_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
