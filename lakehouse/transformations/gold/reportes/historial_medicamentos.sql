-- :afiliacion_id es el seudónimo de afiliación. :sede_id es el ID de la sede activa.
WITH ventas AS (
  SELECT *
  FROM gold.farmacia.fact_venta_farmacia
  WHERE afiliacion_id = CAST(:afiliacion_id AS STRING)
    AND es_completada
    AND almacen_actual IS NOT NULL
    AND (CAST(:sede_id AS INT) IS NULL OR sede_id_actual = CAST(:sede_id AS INT))
), lineas AS (
  SELECT
    venta.venta_id,
    sort_array(collect_list(named_struct(
      'item', linea.item,
      'linea_id', linea.linea_id,
      'producto_id', linea.producto_id,
      'codigo_producto', linea.codigo_producto_actual,
      'producto', linea.producto_actual,
      'unidades', linea.unidades,
      'precio_unitario', linea.precio_unitario,
      'importe_linea', linea.importe_linea
    ))) AS lineas,
    SUM(linea.importe_linea) AS importe_despacho
  FROM gold.farmacia.fact_venta_linea AS linea
  INNER JOIN ventas AS venta ON venta.venta_id = linea.venta_id
  GROUP BY venta.venta_id
), almacenes AS (
  SELECT
    venta.sede_id_actual AS sede_id,
    venta.farmacia_id AS almacen_id,
    venta.almacen_actual AS almacen,
    venta.afiliacion_id,
    COUNT(*) AS cantidad_despachos,
    SUM(COALESCE(linea.importe_despacho, 0)) AS importe_almacen,
    sort_array(collect_list(named_struct(
      'despacho_en', venta.venta_en,
      'venta_id', venta.venta_id,
      'fecha_operativa', venta.fecha_operativa,
      'referencia_documento', COALESCE(venta.codigo_venta, venta.codigo_preventa),
      'prescriptor_id', CASE
        WHEN venta.cuenta_id IS NOT NULL AND upper(trim(venta.almacen_actual)) LIKE 'FARMACIA%'
        THEN venta.prescriptor_id END,
      'lineas', COALESCE(linea.lineas, array()),
      'importe_despacho', COALESCE(linea.importe_despacho, 0)
    ))) AS despachos
  FROM ventas AS venta
  LEFT JOIN lineas AS linea ON linea.venta_id = venta.venta_id
  GROUP BY venta.sede_id_actual, venta.farmacia_id, venta.almacen_actual, venta.afiliacion_id
)
SELECT almacenes.*, SUM(importe_almacen) OVER () AS importe_total
FROM almacenes
ORDER BY almacen, almacen_id;
