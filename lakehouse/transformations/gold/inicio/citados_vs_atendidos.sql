-- Presenta ambos conteos de la misma cohorte de citas.
SELECT fecha_programada AS fecha, sede_id,
       COUNT_IF(es_citada) AS citados,
       COUNT_IF(es_citada AND es_atendida) AS atendidos,
       try_divide(COUNT_IF(es_citada AND es_atendida), COUNT_IF(es_citada)) AS tasa_atencion
FROM gold.agendamiento_medico.fact_citas
WHERE fecha_programada BETWEEN :desde AND :hasta
  AND (:sede_id IS NULL OR sede_id = :sede_id)
GROUP BY fecha_programada, sede_id
ORDER BY fecha, sede_id;
