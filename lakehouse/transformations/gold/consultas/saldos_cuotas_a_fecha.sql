-- El saldo es aditivo entre cuotas del mismo corte.
SELECT fecha_corte, sede_id, COUNT(*) AS cuotas,
       COUNT_IF(saldo_pendiente IS NULL) AS cuotas_con_saldo_desconocido,
       SUM(saldo_por_vencer) AS saldo_por_vencer_conocido,
       SUM(saldo_vencido) AS saldo_vencido_conocido,
       SUM(saldo_pendiente) AS saldo_pendiente_conocido
FROM gold.economia.cuotas_corte
WHERE fecha_corte = :fecha_corte
  AND (:sede_id IS NULL OR sede_id = :sede_id)
GROUP BY fecha_corte, sede_id
ORDER BY sede_id;
