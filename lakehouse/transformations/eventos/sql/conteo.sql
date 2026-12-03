-- Cuántos eventos reproduciría el simulador para las citas con fecha entre :desde y :hasta (vacíos = todas),
-- por día de cita. Cuenta los mismos hitos que sql/citas.sql: reserva, reprogramación, cancelación, llegada o
-- ausencia, triaje, refracción y consulta, con la regla de asistencia de Gold (asistencia_citas): llega quien vino o ya
-- avanzó, falta quien es una ausencia para la regla. El panel suma los días y estima hasta qué fecha llega un envío.
--   eventos: todos los hitos de las citas de ese día.
--   nuevos:  los que todavía no están en Silver (el tablero aún no los tiene): los que envía el panel si no se
--            marca «Enviar anteriores».
WITH rango AS (
  SELECT coalesce(try_cast(nullif(:desde, '') AS DATE), DATE'1900-01-01') AS desde,
         coalesce(try_cast(nullif(:hasta, '') AS DATE), DATE'2999-12-31') AS hasta
), citas AS (
  SELECT c.fecha_programada, c.es_cancelada,
         c.ultima_reprogramacion_en > c.cita_creada_en AS reprogramada,
         coalesce(a.es_asistencia, FALSE)
           OR coalesce(f.triaje_registrado_en, f.refraccion_registrada_en, f.atencion_registrada_en) IS NOT NULL AS vino,
         coalesce(a.es_ausencia, FALSE) AS falto,
         f.triaje_registrado_en IS NOT NULL AS triaje, f.refraccion_registrada_en IS NOT NULL AS refraccion,
         f.atencion_registrada_en IS NOT NULL AS consulta
  FROM gold.agendamiento_medico.fact_citas AS c
  CROSS JOIN rango AS r
  LEFT JOIN gold.agendamiento_medico.asistencia_citas AS a ON a.cita_id = c.cita_id
  LEFT JOIN gold.atenciones.flujo_atenciones AS f ON f.cita_id = c.cita_id AND f.es_atencion_activa
  WHERE c.fecha_programada BETWEEN r.desde AND r.hasta AND c.cita_creada_en IS NOT NULL
), por_dia AS (
  SELECT fecha_programada AS fecha, COUNT(*) AS citas,
         COUNT(*) + COUNT_IF(reprogramada) + COUNT_IF(es_cancelada) + COUNT_IF(vino) + COUNT_IF(falto)
           + COUNT_IF(triaje) + COUNT_IF(refraccion) + COUNT_IF(consulta) AS eventos
  FROM citas
  GROUP BY fecha_programada
), enviados AS (
  -- Hitos de esas citas que ya están en Silver, por día de cita.
  SELECT c.fecha_programada AS fecha, COUNT(*) AS enviados
  FROM (SELECT appointment_id FROM silver.eventos.eventos_cita
        UNION ALL
        SELECT appointment_id FROM silver.eventos.eventos_atencion) AS e
  JOIN gold.agendamiento_medico.fact_citas AS c ON c.cita_id = e.appointment_id
  CROSS JOIN rango AS r
  WHERE c.fecha_programada BETWEEN r.desde AND r.hasta
  GROUP BY c.fecha_programada
)
SELECT d.fecha, d.citas, d.eventos, greatest(d.eventos - coalesce(e.enviados, 0), 0) AS nuevos
FROM por_dia AS d
LEFT JOIN enviados AS e ON e.fecha = d.fecha
ORDER BY d.fecha
