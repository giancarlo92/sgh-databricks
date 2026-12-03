-- :almacen_id es requerido. :producto_id, :busqueda y :nivel_riesgo aceptan NULL.
-- Valores de :nivel_riesgo aceptados por SGH: all, critical, medium, preventive.
WITH filtro AS (
  SELECT
    CAST(:almacen_id AS INT) AS almacen_id,
    CAST(:producto_id AS INT) AS producto_id,
    NULLIF(lower(trim(CAST(:busqueda AS STRING))), '') AS busqueda,
    NULLIF(lower(trim(CAST(:nivel_riesgo AS STRING))), 'all') AS nivel_riesgo
)
SELECT
  stock.fecha_corte,
  stock.fecha_operativa,
  stock.lote_corte,
  stock.sede_id,
  stock.almacen_id,
  stock.producto_id,
  stock.codigo_producto,
  stock.producto,
  stock.presentacion,
  stock.lote,
  stock.fecha_vencimiento,
  stock.unidades,
  stock.dias_restantes,
  stock.es_vencido,
  stock.nivel_riesgo
FROM gold.farmacia.stock_corte AS stock
CROSS JOIN filtro
WHERE stock.es_ultimo_corte_completo
  AND stock.grano = 'lote'
  AND stock.producto_activo
  AND stock.unidades > 0
  AND stock.fecha_vencimiento IS NOT NULL
  AND stock.almacen_id = filtro.almacen_id
  AND (filtro.producto_id IS NULL OR stock.producto_id = filtro.producto_id)
  AND (filtro.nivel_riesgo IS NULL OR stock.nivel_riesgo = filtro.nivel_riesgo)
  AND (
    filtro.busqueda IS NULL
    OR instr(lower(stock.codigo_producto), filtro.busqueda) > 0
    OR instr(lower(stock.producto), filtro.busqueda) > 0
  )
ORDER BY stock.dias_restantes, stock.fecha_vencimiento, stock.codigo_producto, stock.producto_id, stock.lote;
