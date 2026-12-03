-- Consultas del dashboard farmacia. Cada una empieza con '-- @dataset <nombre>: <título>'.

-- @dataset ds_alerta_kpis: Vencimientos · indicadores
-- Último corte completo de inventario con el tipo de producto vigente.
-- El vencimiento solo aplica al tipo Medicamento: monturas y lunas traen fechas de relleno.
WITH ventas AS (
  SELECT l.farmacia_id, l.producto_id, SUM(l.unidades) AS vendidas_90d
  FROM gold.farmacia.fact_venta_linea l
  WHERE l.es_completada
    AND l.fecha_operativa > (SELECT date_sub(MAX(fecha_operativa), 90)
                             FROM gold.farmacia.stock_corte WHERE es_ultimo_corte_completo)
  GROUP BY ALL
)
SELECT
  MAX(st.fecha_operativa) AS inventario_al,
  COUNT_IF(st.grano = 'producto' AND st.bajo_stock_minimo AND v.producto_id IS NOT NULL) AS con_alerta,
  COUNT_IF(st.grano = 'lote' AND st.unidades > 0 AND st.es_vencido AND prod.tipo_producto = 'Medicamento') AS lotes_vencidos,
  COUNT_IF(st.grano = 'lote' AND st.unidades > 0 AND st.es_vencido IS FALSE
           AND st.dias_restantes < 90 AND prod.tipo_producto = 'Medicamento') AS lotes_por_vencer
FROM gold.farmacia.stock_corte st
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = st.sede_id
LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = st.producto_id
LEFT JOIN ventas v ON st.grano = 'producto' AND v.farmacia_id = st.almacen_id AND v.producto_id = st.producto_id
WHERE st.es_ultimo_corte_completo AND st.producto_activo AND (:sede = 'Todas' OR s.nombre = :sede)

-- @dataset ds_alerta_minimo: Vencimientos · bajo stock mínimo
-- Último corte completo de inventario con el tipo de producto vigente.
-- El vencimiento solo aplica al tipo Medicamento: monturas y lunas traen fechas de relleno.
-- Disponible frente al mínimo de los productos bajo el mínimo más vendidos en 90 días.
WITH ventas AS (
  SELECT l.farmacia_id, l.producto_id, SUM(l.unidades) AS vendidas_90d
  FROM gold.farmacia.fact_venta_linea l
  WHERE l.es_completada
    AND l.fecha_operativa > (SELECT date_sub(MAX(fecha_operativa), 90)
                             FROM gold.farmacia.stock_corte WHERE es_ultimo_corte_completo)
  GROUP BY ALL
), alerta AS (
  SELECT left(st.producto, 34) AS producto, st.unidades, st.stock_minimo
  FROM gold.farmacia.stock_corte st
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = st.sede_id
LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = st.producto_id
  JOIN ventas v ON v.farmacia_id = st.almacen_id AND v.producto_id = st.producto_id
  WHERE st.es_ultimo_corte_completo AND st.producto_activo AND (:sede = 'Todas' OR s.nombre = :sede) AND st.grano = 'producto' AND st.bajo_stock_minimo
  ORDER BY v.vendidas_90d DESC, st.stock_minimo - st.unidades DESC, st.codigo_producto
  LIMIT 8
)
SELECT producto, 'Disponible' AS serie, unidades FROM alerta
UNION ALL
SELECT producto, 'Mínimo', stock_minimo FROM alerta

-- @dataset ds_alerta_vencimientos: Vencimientos · próximos
-- Último corte completo de inventario con el tipo de producto vigente.
-- El vencimiento solo aplica al tipo Medicamento: monturas y lunas traen fechas de relleno.
-- Lote más próximo de cada medicamento con existencia, dentro del horizonte de 180 días.
WITH lotes AS (
  SELECT st.producto, st.lote, st.fecha_vencimiento, st.dias_restantes, st.unidades,
         ROW_NUMBER() OVER (PARTITION BY st.producto_id ORDER BY st.dias_restantes, st.lote) AS orden
  FROM gold.farmacia.stock_corte st
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = st.sede_id
LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = st.producto_id
  WHERE st.es_ultimo_corte_completo AND st.producto_activo AND (:sede = 'Todas' OR s.nombre = :sede) AND st.grano = 'lote' AND st.unidades > 0 AND prod.tipo_producto = 'Medicamento'
    AND st.es_vencido IS FALSE AND st.dias_restantes <= 180
)
SELECT left(producto, 34) AS producto, lote, fecha_vencimiento, dias_restantes, unidades,
       CASE WHEN dias_restantes < 90 THEN 'Menos de 90 días' ELSE '90 días o más' END AS riesgo
FROM lotes
WHERE orden = 1
ORDER BY dias_restantes, producto
LIMIT 8

-- @dataset ds_inv_agotamiento: Inventario · se agotan pronto
-- Existencia al cierre del rango: suma de los movimientos del kardex hasta la fecha Hasta.
-- Con todo el kardex coincide con el último corte completo de stock_corte.
-- Días de cobertura = existencia al cierre del rango / ventas diarias de los 30 días previos.
-- La ventana termina en la fecha Hasta o en el último día con ventas registradas, lo que ocurra antes.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), stock AS (
  SELECT k.almacen_id, w.almacen AS almacen, k.producto_id, prod.nombre_producto AS producto,
         SUM(k.delta_unidades) AS unidades, SUM(k.delta_unidades) * COALESCE(MAX(prod.precio_compra), 0) AS valor
  FROM gold.farmacia.fact_kardex k CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = k.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = k.almacen_id
  LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = k.producto_id
  WHERE k.linea_activa AND k.fecha_operativa < periodo.fin AND COALESCE(prod.producto_activo, true)
    AND (:sede = 'Todas' OR s.nombre = :sede) AND (:almacen_inv = 'Todos' OR w.almacen = :almacen_inv)
  GROUP BY k.almacen_id, w.almacen, k.producto_id, prod.nombre_producto
  HAVING SUM(k.delta_unidades) > 0
), ventana AS (
  SELECT LEAST(periodo.fin, date_add(MAX(l.fecha_operativa), 1)) AS fin
  FROM gold.farmacia.fact_venta_linea l CROSS JOIN periodo WHERE l.es_completada GROUP BY periodo.fin
), consumo AS (
  SELECT l.farmacia_id AS almacen_id, l.producto_id, SUM(l.unidades) / 30.0 AS diario
  FROM gold.farmacia.fact_venta_linea l CROSS JOIN ventana
  WHERE l.es_completada AND l.fecha_operativa >= date_sub(ventana.fin, 30) AND l.fecha_operativa < ventana.fin
  GROUP BY ALL
)
SELECT s.producto, s.almacen, s.unidades AS existencia,
       CAST(ROUND(c.diario * 30) AS INT) AS vendidas_30d, CAST(floor(s.unidades / c.diario) AS INT) AS dias_cobertura
FROM stock s JOIN consumo c USING (almacen_id, producto_id)
WHERE s.unidades / c.diario < 30
ORDER BY dias_cobertura, vendidas_30d DESC LIMIT 10

-- @dataset ds_inv_conceptos: Inventario · movimientos por concepto
-- Una distribución entre almacenes sale de uno y entra en otro: aparece en ambos lados.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), kardex AS (
  SELECT k.*, w.almacen AS almacen, prod.nombre_producto AS producto
  FROM gold.farmacia.fact_kardex k CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = k.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = k.almacen_id
  LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = k.producto_id
  WHERE k.linea_activa AND k.fecha_operativa >= periodo.ini AND k.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:almacen_inv = 'Todos' OR w.almacen = :almacen_inv)
)
SELECT COALESCE(concepto, 'Sin concepto') AS concepto, 'Entradas' AS movimiento, COUNT(DISTINCT movimiento_id) AS movimientos
FROM kardex WHERE entradas > 0 GROUP BY ALL
UNION ALL
SELECT COALESCE(concepto, 'Sin concepto'), 'Salidas', COUNT(DISTINCT movimiento_id)
FROM kardex WHERE salidas > 0 GROUP BY ALL

-- @dataset ds_inv_kpis: Inventario · indicadores
-- Existencia al cierre del rango: suma de los movimientos del kardex hasta la fecha Hasta.
-- Con todo el kardex coincide con el último corte completo de stock_corte.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), kardex AS (
  SELECT k.*, w.almacen AS almacen, prod.nombre_producto AS producto
  FROM gold.farmacia.fact_kardex k CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = k.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = k.almacen_id
  LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = k.producto_id
  WHERE k.linea_activa AND k.fecha_operativa >= periodo.ini AND k.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:almacen_inv = 'Todos' OR w.almacen = :almacen_inv)
), stock AS (
  SELECT k.almacen_id, w.almacen AS almacen, k.producto_id, prod.nombre_producto AS producto,
         SUM(k.delta_unidades) AS unidades, SUM(k.delta_unidades) * COALESCE(MAX(prod.precio_compra), 0) AS valor
  FROM gold.farmacia.fact_kardex k CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = k.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = k.almacen_id
  LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = k.producto_id
  WHERE k.linea_activa AND k.fecha_operativa < periodo.fin AND COALESCE(prod.producto_activo, true)
    AND (:sede = 'Todas' OR s.nombre = :sede) AND (:almacen_inv = 'Todos' OR w.almacen = :almacen_inv)
  GROUP BY k.almacen_id, w.almacen, k.producto_id, prod.nombre_producto
  HAVING SUM(k.delta_unidades) > 0
)
SELECT (SELECT COALESCE(SUM(valor), 0) FROM stock) AS valor,
       (SELECT COUNT(DISTINCT producto_id) FROM stock) AS productos,
       (SELECT COALESCE(SUM(entradas), 0) FROM kardex) AS entradas,
       (SELECT COALESCE(SUM(salidas), 0) FROM kardex) AS salidas

-- @dataset ds_inv_salidas: Inventario · salidas por semana y concepto
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), kardex AS (
  SELECT k.*, w.almacen AS almacen, prod.nombre_producto AS producto
  FROM gold.farmacia.fact_kardex k CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = k.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = k.almacen_id
  LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = k.producto_id
  WHERE k.linea_activa AND k.fecha_operativa >= periodo.ini AND k.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:almacen_inv = 'Todos' OR w.almacen = :almacen_inv)
)
SELECT CAST(date_trunc('WEEK', fecha_operativa) AS DATE) AS semana, COALESCE(concepto, 'Sin concepto') AS concepto,
       SUM(salidas) AS unidades
FROM kardex WHERE salidas > 0 GROUP BY ALL

-- @dataset ds_inv_top_salidas: Inventario · top 10 salidas
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), kardex AS (
  SELECT k.*, w.almacen AS almacen, prod.nombre_producto AS producto
  FROM gold.farmacia.fact_kardex k CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = k.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = k.almacen_id
  LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = k.producto_id
  WHERE k.linea_activa AND k.fecha_operativa >= periodo.ini AND k.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:almacen_inv = 'Todos' OR w.almacen = :almacen_inv)
)
SELECT COALESCE(producto, 'Sin nombre') AS producto, SUM(salidas) AS salidas
FROM kardex WHERE salidas > 0
GROUP BY producto_id, producto ORDER BY salidas DESC LIMIT 10

-- @dataset ds_inv_valor: Inventario · valor por almacén
-- Existencia al cierre del rango: suma de los movimientos del kardex hasta la fecha Hasta.
-- Con todo el kardex coincide con el último corte completo de stock_corte.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), stock AS (
  SELECT k.almacen_id, w.almacen AS almacen, k.producto_id, prod.nombre_producto AS producto,
         SUM(k.delta_unidades) AS unidades, SUM(k.delta_unidades) * COALESCE(MAX(prod.precio_compra), 0) AS valor
  FROM gold.farmacia.fact_kardex k CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = k.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = k.almacen_id
  LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = k.producto_id
  WHERE k.linea_activa AND k.fecha_operativa < periodo.fin AND COALESCE(prod.producto_activo, true)
    AND (:sede = 'Todas' OR s.nombre = :sede) AND (:almacen_inv = 'Todos' OR w.almacen = :almacen_inv)
  GROUP BY k.almacen_id, w.almacen, k.producto_id, prod.nombre_producto
  HAVING SUM(k.delta_unidades) > 0
)
SELECT COALESCE(almacen, 'Sin almacén') AS almacen, SUM(valor) AS valor FROM stock GROUP BY ALL

-- @dataset ds_opt_almacenes: Almacenes
SELECT 'Todos' AS almacen UNION ALL
SELECT DISTINCT almacen FROM gold.farmacia.dim_almacen WHERE activo

-- @dataset ds_opt_sedes: Sedes
SELECT 'Todas' AS sede UNION ALL SELECT nombre FROM gold.configuracion.dim_sede

-- @dataset ds_opt_tipos: Tipos de producto con ventas
SELECT 'Todos' AS tipo UNION ALL
SELECT DISTINCT p.tipo_producto
FROM gold.farmacia.fact_venta_linea l
JOIN gold.farmacia.dim_producto p ON p.producto_id = l.producto_id
WHERE l.es_completada AND p.tipo_producto IS NOT NULL

-- @dataset ds_vf_dias: Ventas · por día de la semana
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), lineas AS (
  SELECT l.*, v.venta_id AS venta, w.almacen AS almacen, COALESCE(prod.tipo_producto, 'Sin tipo') AS tipo_producto
  FROM gold.farmacia.fact_venta_linea l
  JOIN gold.farmacia.fact_venta_farmacia v ON v.venta_id = l.venta_id
  CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = l.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = l.farmacia_id
  LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = l.producto_id
  WHERE l.es_completada AND l.fecha_operativa >= periodo.ini AND l.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:almacen_ventas = 'Todos' OR w.almacen = :almacen_ventas)
    AND (:tipo_producto = 'Todos' OR prod.tipo_producto = :tipo_producto)
)
SELECT element_at(array('1 Lun', '2 Mar', '3 Mié', '4 Jue', '5 Vie', '6 Sáb', '7 Dom'), weekday(fecha_operativa) + 1) AS dia, SUM(unidades) AS unidades
FROM lineas GROUP BY ALL

-- @dataset ds_vf_kpis: Ventas · indicadores
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), lineas AS (
  SELECT l.*, v.venta_id AS venta, w.almacen AS almacen, COALESCE(prod.tipo_producto, 'Sin tipo') AS tipo_producto
  FROM gold.farmacia.fact_venta_linea l
  JOIN gold.farmacia.fact_venta_farmacia v ON v.venta_id = l.venta_id
  CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = l.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = l.farmacia_id
  LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = l.producto_id
  WHERE l.es_completada AND l.fecha_operativa >= periodo.ini AND l.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:almacen_ventas = 'Todos' OR w.almacen = :almacen_ventas)
    AND (:tipo_producto = 'Todos' OR prod.tipo_producto = :tipo_producto)
)
SELECT COUNT(DISTINCT venta) AS ventas, COALESCE(SUM(importe_linea), 0) AS importe,
       COALESCE(SUM(unidades), 0) AS unidades,
       COALESCE(try_divide(SUM(importe_linea), COUNT(DISTINCT venta)), 0) AS ticket
FROM lineas

-- @dataset ds_vf_semana: Ventas · por semana
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), lineas AS (
  SELECT l.*, v.venta_id AS venta, w.almacen AS almacen, COALESCE(prod.tipo_producto, 'Sin tipo') AS tipo_producto
  FROM gold.farmacia.fact_venta_linea l
  JOIN gold.farmacia.fact_venta_farmacia v ON v.venta_id = l.venta_id
  CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = l.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = l.farmacia_id
  LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = l.producto_id
  WHERE l.es_completada AND l.fecha_operativa >= periodo.ini AND l.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:almacen_ventas = 'Todos' OR w.almacen = :almacen_ventas)
    AND (:tipo_producto = 'Todos' OR prod.tipo_producto = :tipo_producto)
)
SELECT CAST(date_trunc('WEEK', fecha_operativa) AS DATE) AS semana, SUM(unidades) AS unidades,
       SUM(importe_linea) AS importe
FROM lineas GROUP BY ALL

-- @dataset ds_vf_top: Ventas · top 10 por unidades
-- Los 10 productos con más unidades vendidas; el importe no decide el orden.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), lineas AS (
  SELECT l.*, v.venta_id AS venta, w.almacen AS almacen, COALESCE(prod.tipo_producto, 'Sin tipo') AS tipo_producto
  FROM gold.farmacia.fact_venta_linea l
  JOIN gold.farmacia.fact_venta_farmacia v ON v.venta_id = l.venta_id
  CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = l.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = l.farmacia_id
  LEFT JOIN gold.farmacia.dim_producto prod ON prod.producto_id = l.producto_id
  WHERE l.es_completada AND l.fecha_operativa >= periodo.ini AND l.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:almacen_ventas = 'Todos' OR w.almacen = :almacen_ventas)
    AND (:tipo_producto = 'Todos' OR prod.tipo_producto = :tipo_producto)
)
SELECT producto_actual AS producto, SUM(unidades) AS unidades, COUNT(DISTINCT venta) AS ventas,
       SUM(importe_linea) AS importe
FROM lineas GROUP BY producto_id, producto_actual
ORDER BY unidades DESC, ventas DESC, producto LIMIT 10
