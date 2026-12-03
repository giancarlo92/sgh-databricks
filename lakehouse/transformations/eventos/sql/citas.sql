-- Eventos que reproduce el simulador (notebooks/simulador.py): una fila por hito real de cada cita de Gold cuya
-- fecha programada cae entre :desde y :hasta (vacíos = todas). Si el paciente vino o no lo decide la regla de
-- asistencia de Gold (gold.agendamiento_medico.asistencia_citas): vino si tuvo triaje, refracción, consulta o un
-- cobro con importe y sin anular de la cuenta de su cita. Cada hito sale con su hora real:
--   reserva            fact_citas.cita_creada_en
--   reprogramación     fact_citas.ultima_reprogramacion_en
--   cancelación        fact_citas.cita_actualizada_en de las citas canceladas
--   llegada            cuando el paciente vino (es_asistencia) o la atención avanzó: flujo_atenciones.atencion_creada_en
--                      si fue el día de la cita; si no, lo primero entre la hora de la cita, sus hitos y el primer cobro
--                      de ese día. Así una cita con cobro y sin hitos (OCT, retina, procedimientos...) llega, no falta.
--   no asistió         15 minutos después de su hora, si es una ausencia para la regla (es_ausencia): no se canceló, su
--                      día ya pasó y no tiene hito ni cobro
--   triaje, refracción y consulta: flujo_atenciones.triaje_registrado_en, refraccion_registrada_en y
--                      atencion_registrada_en de la atención activa, como en la regla
-- Ningún hito queda antes de la reserva. El orden es el de la clínica: por hora real.
-- Con :solo_nuevos = true salen solo los hitos que todavía no están en Silver (el tablero aún no los tiene); con false
-- (o vacío) salen todos, también los ya enviados. Un hito es la misma cita y el mismo tipo: tiene el mismo event_id.
WITH rango AS (
  SELECT coalesce(try_cast(nullif(:desde, '') AS DATE), DATE'1900-01-01') AS desde,
         coalesce(try_cast(nullif(:hasta, '') AS DATE), DATE'2999-12-31') AS hasta,
         coalesce(try_cast(nullif(CAST(:solo_nuevos AS STRING), '') AS BOOLEAN), FALSE) AS solo_nuevos
), cobros AS (
  -- Primer cobro del día de la cita, con la misma condición de asistencia_citas: cobro de caja con importe, de la
  -- atención activa y cuyo comprobante no se anuló.
  SELECT f.cita_id, MIN(m.operacion_en) AS cobro
  FROM gold.atenciones.flujo_atenciones AS f
  JOIN gold.agendamiento_medico.fact_citas AS c ON c.cita_id = f.cita_id
  JOIN gold.economia.fact_movimientos_caja AS m ON m.cuenta_id = f.cuenta_id AND m.fecha_operativa = c.fecha_programada
  LEFT ANTI JOIN gold.economia.fact_movimientos_caja AS x
    ON x.tipo_movimiento = 'anulacion' AND x.comprobante_id = m.comprobante_id
  WHERE f.es_atencion_activa AND m.tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota') AND m.importe_cobrado > 0
  GROUP BY f.cita_id
), citas AS (
  SELECT c.cita_id, c.afiliacion_id, s.nombre AS sede, c.especialidad, c.profesional_id, c.inicio_programado,
         c.cita_creada_en AS reserva, c.es_cancelada, f.atencion_id, f.encuentro_id,
         f.triaje_registrado_en AS triaje, f.refraccion_registrada_en AS refraccion, f.atencion_registrada_en AS consulta,
         coalesce(a.es_asistencia, FALSE)
           OR coalesce(f.triaje_registrado_en, f.refraccion_registrada_en, f.atencion_registrada_en) IS NOT NULL AS vino,
         coalesce(a.es_ausencia, FALSE) AS falto,
         -- SGH crea la atención al reservar: solo cuenta como llegada si fue el mismo día de la cita. Si se reservó
         -- antes, la llegada es la hora de la cita, salvo que un hito o el cobro de ese día sean anteriores.
         greatest(c.cita_creada_en, CASE
           WHEN CAST(from_utc_timestamp(f.atencion_creada_en, 'America/Lima') AS DATE) = c.fecha_programada
             THEN f.atencion_creada_en
           ELSE least(c.inicio_programado, f.triaje_registrado_en, f.refraccion_registrada_en, f.atencion_registrada_en,
                      k.cobro)
         END) AS llegada,
         greatest(c.cita_creada_en, c.ultima_reprogramacion_en) AS reprogramacion,
         greatest(c.cita_creada_en, c.cita_actualizada_en) AS cancelacion,
         greatest(c.cita_creada_en, c.inicio_programado) + INTERVAL 15 MINUTES AS ausencia
  FROM gold.agendamiento_medico.fact_citas AS c
  CROSS JOIN rango AS r
  LEFT JOIN gold.agendamiento_medico.asistencia_citas AS a ON a.cita_id = c.cita_id
  LEFT JOIN gold.configuracion.dim_sede AS s ON s.sede_id = c.sede_id
  -- Solo la atención activa: la anulada (la de una cita cancelada) no cuenta en la regla.
  LEFT JOIN gold.atenciones.flujo_atenciones AS f ON f.cita_id = c.cita_id AND f.es_atencion_activa
  LEFT JOIN cobros AS k ON k.cita_id = c.cita_id
  WHERE c.fecha_programada BETWEEN r.desde AND r.hasta AND c.cita_creada_en IS NOT NULL
), hitos AS (
  SELECT c.*, h.topico, h.tipo, h.momento
  FROM citas AS c
  LATERAL VIEW stack(8,
    'sgh.citas.eventos', 'appointment_booked', reserva,
    'sgh.citas.eventos', 'appointment_rescheduled', CASE WHEN reprogramacion > reserva THEN reprogramacion END,
    'sgh.citas.eventos', 'appointment_cancelled', CASE WHEN es_cancelada THEN cancelacion END,
    'sgh.citas.eventos', 'patient_checked_in', CASE WHEN vino THEN llegada END,
    'sgh.citas.eventos', 'patient_no_show', CASE WHEN falto THEN ausencia END,
    'sgh.atencion.eventos', 'triage_completed', triaje,
    'sgh.atencion.eventos', 'refraction_completed', refraccion,
    'sgh.atencion.eventos', 'consultation_completed', consulta
  ) h AS topico, tipo, momento
  WHERE h.momento IS NOT NULL
), numerados AS (
  -- La secuencia se cuenta sobre todos los hitos de la cita, antes de quitar los ya enviados: así un hito sale
  -- siempre igual, se envíe solo o con los demás.
  SELECT *, row_number() OVER (PARTITION BY cita_id ORDER BY momento, tipo) AS secuencia
  FROM hitos
), enviados AS (
  SELECT appointment_id AS cita_id, event_type AS tipo FROM silver.eventos.eventos_cita
  UNION ALL
  SELECT appointment_id, event_type FROM silver.eventos.eventos_atencion
)
SELECT n.topico, n.tipo, n.momento, n.cita_id, n.afiliacion_id, n.sede, n.especialidad, n.profesional_id,
       n.inicio_programado, n.atencion_id, n.encuentro_id, n.secuencia
FROM numerados AS n
CROSS JOIN rango AS r
LEFT JOIN enviados AS e ON r.solo_nuevos AND e.cita_id = n.cita_id AND e.tipo = n.tipo
WHERE e.cita_id IS NULL
ORDER BY n.momento, n.cita_id, n.secuencia
