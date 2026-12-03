SELECT profesional_id AS medico_id, COUNT(DISTINCT atencion_id) AS atenciones
FROM gold.atenciones.flujo_atenciones
WHERE es_completada AND profesional_id IS NOT NULL
  AND fecha_atencion BETWEEN :desde AND :hasta
  AND (:sede_id IS NULL OR sede_id = :sede_id)
GROUP BY profesional_id
ORDER BY atenciones DESC, medico_id
LIMIT 5;
