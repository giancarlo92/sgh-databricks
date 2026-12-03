-- Valores de muestra tomados de Gold para probar las consultas de inicio/ y reportes/ con parámetros.
-- Los usa el notebook verificar_consultas.py del job SGH - Verificación gold.
WITH periodo AS (
  SELECT MIN(fecha) AS desde, MAX(fecha) AS hasta FROM gold.configuracion.dim_fecha
), caja AS (
  SELECT sede_reporte_id AS sede_caja, fecha_operativa AS fecha_caja
  FROM gold.economia.fact_movimientos_caja
  WHERE es_movimiento_arqueo AND sede_reporte_id IS NOT NULL AND fecha_operativa IS NOT NULL
  ORDER BY fecha_operativa DESC, sede_reporte_id
  LIMIT 1
), kardex AS (
  SELECT almacen_id AS almacen_kardex, producto_id AS producto_kardex, fecha_operativa AS fecha_kardex
  FROM gold.farmacia.fact_kardex
  WHERE almacen_id IS NOT NULL AND producto_id IS NOT NULL AND fecha_operativa IS NOT NULL
  ORDER BY fecha_operativa DESC, almacen_id, producto_id
  LIMIT 1
), ventas AS (
  SELECT
    COALESCE(MIN(farmacia_id) FILTER (WHERE es_completada AND comprobante_id IS NULL),
      MIN(farmacia_id)) AS almacen_venta,
    MIN(afiliacion_id) FILTER (WHERE es_completada AND almacen_actual IS NOT NULL) AS afiliacion_historial
  FROM gold.farmacia.fact_venta_farmacia
), inventario AS (
  SELECT
    MIN(almacen_id) FILTER (WHERE grano = 'producto') AS almacen_stock,
    MIN(almacen_id) FILTER (WHERE grano = 'lote' AND fecha_vencimiento IS NOT NULL) AS almacen_vencimientos,
    MIN(fecha_vencimiento) FILTER (WHERE grano = 'lote' AND es_vencido IS FALSE) AS inicio_vencimiento,
    MAX(fecha_vencimiento) FILTER (WHERE grano = 'lote' AND es_vencido IS FALSE) AS fin_vencimiento
  FROM gold.farmacia.stock_corte
  WHERE es_ultimo_corte_completo AND producto_activo AND unidades > 0
)
SELECT periodo.*, caja.*, kardex.*, ventas.*,
  inventario.almacen_stock, inventario.almacen_vencimientos,
  COALESCE(inventario.inicio_vencimiento, periodo.desde) AS inicio_vencimiento,
  COALESCE(inventario.fin_vencimiento, periodo.hasta) AS fin_vencimiento
FROM periodo
CROSS JOIN ventas
CROSS JOIN inventario
LEFT JOIN caja ON true
LEFT JOIN kardex ON true
