-- Una suspensión puede tener varios motivos. Cada uno cuenta una vez por suspensión.
SELECT s.sede_id, m.grupo_id, m.grupo, m.motivo_id, m.motivo,
       COUNT(DISTINCT s.suspension_id) AS suspensiones
FROM gold.centro_quirurgico.suspensiones s
LATERAL VIEW OUTER explode(s.motivos) detalle AS m
WHERE s.activo AND s.fecha_suspendida BETWEEN :desde AND :hasta
  AND (:sede_id IS NULL OR s.sede_id = :sede_id)
GROUP BY s.sede_id, m.grupo_id, m.grupo, m.motivo_id, m.motivo
ORDER BY suspensiones DESC, sede_id, grupo_id, motivo_id;
