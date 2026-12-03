SELECT especialidad_id, especialidad, COUNT(DISTINCT atencion_id) AS atenciones
FROM gold.atenciones.flujo_atenciones
WHERE es_completada AND especialidad_id IS NOT NULL
  AND fecha_atencion BETWEEN :desde AND :hasta
  AND (:sede_id IS NULL OR sede_id = :sede_id)
GROUP BY especialidad_id, especialidad
ORDER BY atenciones DESC, especialidad_id
LIMIT 5;
