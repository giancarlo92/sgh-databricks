SELECT tipo_actividad, codigo, descripcion, ojo, COUNT(*) AS registros,
       COUNT(DISTINCT encuentro_id) AS encuentros
FROM gold.atenciones.fact_actividad_clinica
WHERE es_atencion_activa AND tipo_actividad IN ('diagnostico', 'procedimiento')
  AND fecha_operativa BETWEEN :desde AND :hasta
  AND (:sede_id IS NULL OR sede_id = :sede_id)
GROUP BY tipo_actividad, codigo, descripcion, ojo
ORDER BY tipo_actividad, registros DESC, codigo, ojo;
