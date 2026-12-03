-- El rango del gráfico filtra las fechas de vencimiento del último corte completo.
SELECT nivel_riesgo, COUNT(*) AS lotes, SUM(unidades) AS unidades
FROM gold.farmacia.stock_corte
WHERE es_ultimo_corte_completo AND grano = 'lote'
  AND producto_activo AND unidades > 0 AND es_vencido IS FALSE
  AND fecha_vencimiento BETWEEN :desde AND :hasta
  AND (:sede_id IS NULL OR sede_id = :sede_id)
GROUP BY nivel_riesgo
ORDER BY MIN(dias_restantes), nivel_riesgo;
