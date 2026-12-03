-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REPLACE TABLE silver.economia.payment_voucher_cancellation
USING DELTA
COMMENT 'payment_voucher_cancellation con su última foto completa y válida en Silver (SCD 1)'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM economia_payment_voucher_cancellation_fotos
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT dato.`id`, dato.`payment_voucher_id`, dato.`is_past_date`, dato.`authorized_by`, dato.`reason`, dato.`products_returned`, dato.`cancelled_at`, dato.`cancelled_by`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM economia_payment_voucher_cancellation_calidad AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;
