-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.configuracion.cie10_clinical_ophthalmological
USING DELTA
COMMENT 'cie10_clinical_ophthalmological con su última foto completa y válida en Silver (SCD 1)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM configuracion_cie10_clinical_ophthalmological_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`code`, dato.`description`, dato.`is_active`, dato.`description_normalized`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM configuracion_cie10_clinical_ophthalmological_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
