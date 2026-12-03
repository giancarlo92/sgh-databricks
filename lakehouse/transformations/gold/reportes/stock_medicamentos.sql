-- :almacen_id es requerido. :producto_id y :busqueda (código o nombre) aceptan NULL.
WITH filtro AS (
  SELECT
    CAST(:almacen_id AS INT) AS almacen_id,
    CAST(:producto_id AS INT) AS producto_id,
    NULLIF(lower(trim(CAST(:busqueda AS STRING))), '') AS busqueda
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
  stock.unidades,
  SUM(stock.unidades) OVER () AS total_unidades
FROM gold.farmacia.stock_corte AS stock
CROSS JOIN filtro
WHERE stock.es_ultimo_corte_completo
  AND stock.grano = 'producto'
  AND stock.producto_activo
  AND stock.unidades > 0
  AND stock.almacen_id = filtro.almacen_id
  AND (filtro.producto_id IS NULL OR stock.producto_id = filtro.producto_id)
  AND (
    filtro.busqueda IS NULL
    OR instr(lower(stock.codigo_producto), filtro.busqueda) > 0
    OR instr(lower(stock.producto), filtro.busqueda) > 0
  )
ORDER BY stock.codigo_producto, stock.producto_id;
