-- Las dos series usan sus propias fechas. La tasa usa la cohorte programada.
WITH serie AS (
  SELECT fecha_programada AS fecha, sede_id, COUNT(*) AS programadas,
         COUNT_IF(tiene_parte_realizado) AS programadas_con_parte, CAST(0 AS BIGINT) AS realizadas
  FROM gold.centro_quirurgico.cirugias_programadas
  WHERE activo AND fecha_programada BETWEEN :desde AND :hasta
    AND (:sede_id IS NULL OR sede_id = :sede_id)
  GROUP BY fecha_programada, sede_id

  UNION ALL

  SELECT fecha_realizada, sede_id, 0, 0, COUNT(*)
  FROM gold.centro_quirurgico.cirugias_realizadas
  WHERE activo AND fecha_realizada BETWEEN :desde AND :hasta
    AND (:sede_id IS NULL OR sede_id = :sede_id)
  GROUP BY fecha_realizada, sede_id
)
SELECT fecha, sede_id, SUM(programadas) AS programadas, SUM(realizadas) AS realizadas,
       SUM(programadas_con_parte) AS programadas_con_parte,
       try_divide(SUM(programadas_con_parte), SUM(programadas)) AS tasa_realizacion
FROM serie
GROUP BY fecha, sede_id
ORDER BY fecha, sede_id;
