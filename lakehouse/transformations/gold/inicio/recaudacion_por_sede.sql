-- Usa la sede de la caja según la misma referencia que el Balance General.
SELECT c.sede_reporte_id AS sede_id, s.nombre AS sede, SUM(c.importe_cobrado) AS recaudacion
FROM gold.economia.fact_movimientos_caja c
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_reporte_id
WHERE c.fecha_operativa BETWEEN :desde AND :hasta
  AND c.tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota')
  AND (:sede_id IS NULL OR c.sede_reporte_id = :sede_id)
GROUP BY c.sede_reporte_id, s.nombre
ORDER BY recaudacion DESC, sede_id;
