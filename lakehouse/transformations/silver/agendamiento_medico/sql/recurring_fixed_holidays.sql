-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.agendamiento_medico.recurring_fixed_holidays
USING DELTA
COMMENT 'recurring_fixed_holidays con su última foto completa y válida en Silver (SCD 1)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM agenda_recurring_fixed_holidays_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`id`, dato.`month`, dato.`day`, dato.`name`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM agenda_recurring_fixed_holidays_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
