-- Fechas inclusivas de America/Lima. La aplicación pasa la sede activa y el identificador del cajero.
-- NULL o ALL en cajero_id incluye los movimientos de todos los cajeros de la sede.
WITH filtros AS (
  SELECT CAST(:desde AS DATE) AS desde, CAST(:hasta AS DATE) AS hasta,
    CAST(:sede_id AS INT) AS sede_id,
    NULLIF(NULLIF(TRIM(CAST(:cajero_id AS STRING)), ''), 'ALL') AS cajero_id
), movimientos AS (
  SELECT m.*
  FROM gold.economia.fact_movimientos_caja AS m
  CROSS JOIN filtros AS f
  WHERE m.es_movimiento_arqueo
    AND (f.desde IS NULL OR m.fecha_operativa >= f.desde)
    AND (f.hasta IS NULL OR m.fecha_operativa <= f.hasta)
    AND m.sede_reporte_id = f.sede_id
    AND (f.cajero_id IS NULL OR m.cajero_id = f.cajero_id)
), resumen AS (
  SELECT
    COUNT_IF(tipo_movimiento = 'cobro_comprobante') AS comprobantes_cobrados,
    COUNT_IF(tipo_movimiento = 'cobro_cuota') AS cuotas_cobradas,
    COUNT_IF(tipo_movimiento = 'anulacion') AS comprobantes_anulados,
    COUNT_IF(tipo_movimiento = 'egreso') AS egresos,
    COALESCE(SUM(importe_cobrado), 0) AS total_cobrado,
    COALESCE(SUM(importe_anulado), 0) AS total_anulado,
    COALESCE(SUM(importe_egreso), 0) AS total_egresos,
    COALESCE(SUM(importe_cobrado - importe_egreso), 0) AS neto_caja
  FROM movimientos
), detalle AS (
  SELECT SORT_ARRAY(COLLECT_LIST(STRUCT(
    operacion_en, movimiento_id, tipo_movimiento, caja_id, cajero_id, sede_id, sede_reporte_id,
    comprobante_id, cuota_id, egreso_id, comisionista_id, cuenta_id, referencia_documento,
    tipo_comprobante, fecha_operativa, fecha_emision, fecha_pago, anulado_en,
    importe_documento, importe_original, importe_descuento, importe_cobrado, importe_anulado,
    importe_egreso, medios_pago
  )), false) AS movimientos
  FROM movimientos
), medios AS (
  SELECT cajero_id, movimiento_id, medio.medio_pago_id, medio.importe
  FROM movimientos
  LATERAL VIEW EXPLODE(medios_pago) desglose AS medio
  WHERE tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota')
), resumen_medios AS (
  SELECT GROUPING(cajero_id) = 1 AS es_consolidado, cajero_id, medio_pago_id,
    CASE medio_pago_id
      WHEN 1 THEN 'Efectivo'
      WHEN 2 THEN 'Tarjeta'
      WHEN 3 THEN 'Transferencia'
      WHEN 4 THEN 'Yape/Plin'
      ELSE 'Sin tipo'
    END AS medio_pago,
    COUNT(DISTINCT movimiento_id) AS cantidad_cobros,
    SUM(importe) AS total_por_medio
  FROM medios
  GROUP BY GROUPING SETS ((medio_pago_id), (cajero_id, medio_pago_id))
), resumen_comprobantes AS (
  SELECT tipo_movimiento, COALESCE(tipo_comprobante, 'Sin tipo') AS tipo_comprobante,
    COUNT(*) AS cantidad,
    SUM(importe_cobrado) AS total_cobrado,
    SUM(importe_anulado) AS total_anulado
  FROM movimientos
  WHERE tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota', 'anulacion')
  GROUP BY tipo_movimiento, COALESCE(tipo_comprobante, 'Sin tipo')
), resumen_cajeros AS (
  SELECT cajero_id,
    SUM(importe_cobrado) AS total_cobrado,
    SUM(importe_anulado) AS total_anulado,
    SUM(importe_egreso) AS total_egresos,
    SUM(importe_cobrado - importe_egreso) AS neto_caja
  FROM movimientos
  GROUP BY cajero_id
)
SELECT f.desde, f.hasta, f.sede_id, f.cajero_id, r.*, d.movimientos,
  cm.por_medio_pago, cv.por_tipo_comprobante, cj.por_cajero
FROM filtros AS f
CROSS JOIN resumen AS r
CROSS JOIN detalle AS d
CROSS JOIN (
  SELECT SORT_ARRAY(COLLECT_LIST(STRUCT(
    es_consolidado, cajero_id, medio_pago_id, medio_pago, cantidad_cobros, total_por_medio
  ))) AS por_medio_pago
  FROM resumen_medios
) AS cm
CROSS JOIN (
  SELECT SORT_ARRAY(COLLECT_LIST(STRUCT(
    tipo_movimiento, tipo_comprobante, cantidad, total_cobrado, total_anulado
  ))) AS por_tipo_comprobante
  FROM resumen_comprobantes
) AS cv
CROSS JOIN (
  SELECT SORT_ARRAY(COLLECT_LIST(STRUCT(
    cajero_id, total_cobrado, total_anulado, total_egresos, neto_caja
  ))) AS por_cajero
  FROM resumen_cajeros
) AS cj;
