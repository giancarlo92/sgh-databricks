CREATE OR REPLACE TABLE silver.economia.alertas_conciliacion
USING DELTA
COMMENT 'Referencias de caja, cuotas e ingresos y egresos que requieren revisión'
AS
SELECT 'payment_voucher_payment' AS tabla, cobro.id, cobro.snapshot_at, cobro.ingest_run_id,
  CASE WHEN cuota.id IS NULL THEN 'cuota_sin_coincidencia' ELSE 'cuota_de_otro_comprobante' END AS alerta
FROM payment_voucher_payment AS cobro
LEFT JOIN payment_plan_installments AS cuota ON cobro.installment_id = cuota.id
WHERE cobro.installment_id IS NOT NULL AND (cuota.id IS NULL OR NOT (cuota.payment_voucher_id <=> cobro.payment_voucher_id))
UNION ALL
SELECT 'payment_voucher', comprobante.id, comprobante.snapshot_at, comprobante.ingest_run_id,
  CASE WHEN sesion.id IS NULL THEN 'sesion_sin_coincidencia' ELSE 'caja_de_otra_sesion' END
FROM payment_voucher AS comprobante
LEFT JOIN cash_register_management AS sesion ON comprobante.cash_register_management_id = sesion.id
WHERE comprobante.cash_register_management_id IS NOT NULL
  AND (sesion.id IS NULL OR (comprobante.cash_register_id IS NOT NULL AND NOT (comprobante.cash_register_id <=> sesion.cash_register_id)))
UNION ALL
SELECT 'cash_in_out', movimiento.id, movimiento.snapshot_at, movimiento.ingest_run_id,
  CASE WHEN sesion.id IS NULL THEN 'sesion_sin_coincidencia' ELSE 'caja_de_otra_sesion' END
FROM cash_in_out AS movimiento
LEFT JOIN cash_register_management AS sesion ON movimiento.cash_register_management_id = sesion.id
WHERE movimiento.cash_register_management_id IS NOT NULL
  AND (sesion.id IS NULL OR (movimiento.cash_register_id IS NOT NULL AND NOT (movimiento.cash_register_id <=> sesion.cash_register_id)));
