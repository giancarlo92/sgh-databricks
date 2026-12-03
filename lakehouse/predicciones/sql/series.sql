-- Series diarias que pronostica el job SGH - Pronósticos: una fila por serie, sede y día con actividad.
-- Los días sin actividad los rellena el notebook con 0. Las ventas de farmacia no tienen sede (NULL):
-- de ellas solo se pronostica el total.

SELECT 'Atenciones' AS serie, a.fecha_admision AS fecha, COALESCE(s.nombre, 'Sin sede') AS sede,
       CAST(COUNT(DISTINCT a.atencion_id) AS DOUBLE) AS valor
FROM gold.atenciones.flujo_atenciones AS a
LEFT JOIN gold.configuracion.dim_sede AS s ON s.sede_id = a.sede_id
WHERE a.es_atencion_activa
GROUP BY ALL

UNION ALL

SELECT 'Citas', c.fecha_programada, COALESCE(s.nombre, 'Sin sede'), CAST(COUNT_IF(c.es_citada) AS DOUBLE)
FROM gold.agendamiento_medico.fact_citas AS c
LEFT JOIN gold.configuracion.dim_sede AS s ON s.sede_id = c.sede_id
GROUP BY ALL

UNION ALL

-- Recaudación con el alcance del Arqueo de Caja.
SELECT 'Recaudación (S/)', m.fecha_operativa, COALESCE(s.nombre, 'Sin sede'), CAST(SUM(m.importe_cobrado) AS DOUBLE)
FROM gold.economia.fact_movimientos_caja AS m
LEFT JOIN gold.configuracion.dim_sede AS s ON s.sede_id = m.sede_reporte_id
WHERE m.es_movimiento_arqueo
GROUP BY ALL

UNION ALL

SELECT 'Unidades vendidas', fecha_operativa, CAST(NULL AS STRING), CAST(SUM(unidades) AS DOUBLE)
FROM gold.farmacia.fact_venta_linea
WHERE es_completada
GROUP BY ALL

UNION ALL

SELECT 'Importe vendido (S/)', fecha_operativa, CAST(NULL AS STRING), CAST(SUM(importe_linea) AS DOUBLE)
FROM gold.farmacia.fact_venta_linea
WHERE es_completada
GROUP BY ALL
