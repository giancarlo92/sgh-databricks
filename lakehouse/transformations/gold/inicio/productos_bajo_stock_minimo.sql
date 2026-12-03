SELECT sede_id, almacen_id, producto_id, codigo_producto, producto, unidades, stock_minimo,
       stock_minimo - unidades AS faltante_al_minimo, fecha_corte
FROM gold.farmacia.stock_corte
WHERE es_ultimo_corte_completo AND grano = 'producto'
  AND producto_activo AND bajo_stock_minimo
  AND (:sede_id IS NULL OR sede_id = :sede_id)
ORDER BY faltante_al_minimo DESC, sede_id, almacen_id, producto_id;
