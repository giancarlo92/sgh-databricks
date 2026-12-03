CREATE OR REPLACE TABLE silver.admision.sex
USING DELTA
COMMENT 'Catálogo vigente de Admisión para sex'
AS
SELECT id AS sex_id, nombre AS sex_name, ingest_run_id, snapshot_at, _source_file
FROM admision_catalogos_vigentes
WHERE tabla = 'sex';
