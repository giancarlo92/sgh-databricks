CREATE OR REPLACE TABLE silver.centro_quirurgico.alertas_suspension
USING DELTA
COMMENT 'Suspensiones con causa o grupo que requiere conciliación'
AS
SELECT detalle.id, detalle.suspension_id, detalle.suspension_reason_id, detalle.group_id,
  CASE WHEN motivo.id IS NULL THEN 'motivo_sin_coincidencia' ELSE 'motivo_de_otro_grupo' END AS alerta,
  detalle.snapshot_at, detalle.ingest_run_id
FROM surgery_suspension_detail AS detalle
LEFT JOIN surgery_suspension_reason AS motivo ON detalle.suspension_reason_id = motivo.id
WHERE detalle.suspension_reason_id IS NOT NULL AND (motivo.id IS NULL OR NOT (motivo.group_id <=> detalle.group_id));
