-- Fechas inclusivas de America/Lima. La sede es la de la caja vigente en Silver.
WITH filtros AS (
  SELECT CAST(:desde AS DATE) AS desde, CAST(:hasta AS DATE) AS hasta, CAST(:sede_id AS INT) AS sede_id
)
SELECT f.sede_id, f.desde, f.hasta,
  COALESCE(COUNT_IF(m.tipo_movimiento = 'cobro_comprobante'), 0) AS comprobantes_cobrados,
  COALESCE(COUNT_IF(m.tipo_movimiento = 'cobro_cuota'), 0) AS cuotas_cobradas,
  COALESCE(COUNT_IF(m.tipo_movimiento = 'anulacion'), 0) AS comprobantes_anulados,
  COALESCE(COUNT_IF(m.tipo_movimiento = 'egreso'), 0) AS egresos,
  COALESCE(SUM(m.importe_cobrado), 0) AS total_cobrado,
  COALESCE(SUM(m.importe_anulado), 0) AS total_anulado,
  COALESCE(SUM(m.importe_egreso), 0) AS total_egresos,
  COALESCE(SUM(m.importe_cobrado - m.importe_egreso), 0) AS neto_caja
FROM filtros AS f
LEFT JOIN gold.economia.fact_movimientos_caja AS m
  ON m.es_movimiento_arqueo
  AND m.sede_reporte_id = f.sede_id
  AND (f.desde IS NULL OR m.fecha_operativa >= f.desde)
  AND (f.hasta IS NULL OR m.fecha_operativa <= f.hasta)
GROUP BY f.sede_id, f.desde, f.hasta;
