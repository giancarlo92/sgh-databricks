-- Un corte diario observado, con país opcional.
SELECT fecha_corte, pais_id, departamento_id, provincia_id, distrito_id,
       afiliaciones_activas, afiliaciones_inactivas, registros_desactivados
FROM gold.admision.afiliaciones_corte
WHERE fecha_corte = :fecha_corte
  AND (:pais_id IS NULL OR pais_id = :pais_id)
ORDER BY pais_id, departamento_id, provincia_id, distrito_id;
