-- Eventos (pipeline SGH - eventos, lakehouse/transformations/eventos): una fila por cita que llegó por eventos, con sus hitos tal como
-- llegaron y lo que dice SGH de esa misma cita (fecha, estado, pago en caja). Sin nombres ni montos: el tablero
-- cruza con gold.admision.dim_paciente y gold.personal.dim_profesional al consultar, para que apliquen las máscaras.
-- resultado_sgh es el resultado según la regla de asistencia de Gold (gold.agendamiento_medico.asistencia_citas, la
-- misma de la feature table y de SGH · Ausencias): el paciente vino si tuvo triaje, refracción, consulta o un cobro
-- sin anular de la cuenta de su cita. coincide_con_sgh compara el resultado de los eventos con ese.
-- Es una vista (no materializada): lee Silver al consultar, así el tablero muestra lo que el pipeline SGH - eventos
-- acaba de procesar, sin recalcular Gold. Los usuarios solo necesitan permiso sobre esta vista, no sobre Silver.
-- Lakeflow no aplica COMMENT por columna en las vistas: cada columna hereda el comentario de su columna de origen.
CREATE VIEW gold.eventos.recorrido_citas
COMMENT 'Una fila por cita que llegó por eventos: hitos del flujo de eventos cruzados con la cita real de SGH'
AS
WITH cita AS (
  SELECT correlation_id, COUNT(*) AS eventos_cita,
         max_by(appointment_id, occurred_at) AS cita_id, max_by(patient_id, occurred_at) AS afiliacion_id,
         max_by(sede, occurred_at) AS sede, max_by(especialidad, occurred_at) AS especialidad,
         max_by(profesional_id, occurred_at) AS profesional_id,
         MIN(occurred_at) FILTER (WHERE event_type = 'appointment_booked') AS reserva_at,
         MIN(occurred_at) FILTER (WHERE event_type = 'patient_checked_in') AS llegada_at,
         MIN(occurred_at) FILTER (WHERE event_type = 'appointment_cancelled') AS cancelacion_at,
         MIN(occurred_at) FILTER (WHERE event_type = 'patient_no_show') AS ausencia_at,
         COUNT_IF(event_type = 'appointment_rescheduled') AS reprogramaciones,
         MAX(recorded_at) AS ultimo_mensaje_at
  FROM silver.eventos.eventos_cita
  WHERE es_simulado IS TRUE AND correlation_id IS NOT NULL
  GROUP BY correlation_id
), atencion AS (
  SELECT correlation_id, COUNT(*) AS eventos_atencion,
         max_by(clinical_attention_id, occurred_at) AS atencion_id, max_by(encounter_id, occurred_at) AS encuentro_id,
         MIN(occurred_at) FILTER (WHERE event_type = 'triage_completed') AS triaje_at,
         MIN(occurred_at) FILTER (WHERE event_type = 'refraction_completed') AS refraccion_at,
         MIN(occurred_at) FILTER (WHERE event_type = 'consultation_completed') AS consulta_at,
         MAX(recorded_at) AS ultimo_mensaje_at
  FROM silver.eventos.eventos_atencion
  WHERE es_simulado IS TRUE AND correlation_id IS NOT NULL
  GROUP BY correlation_id
), pagos AS (
  SELECT f.cita_id, MIN(m.operacion_en) AS pago_at
  FROM gold.atenciones.flujo_atenciones AS f
  JOIN gold.economia.fact_movimientos_caja AS m ON m.cuenta_id = f.cuenta_id AND m.importe_cobrado > 0
  GROUP BY f.cita_id
), regla AS (
  -- El resultado de la regla con los nombres del tablero. Una cita cuyo día aún no pasa no tiene resultado final:
  -- se compara con lo que ya registró SGH (consulta completada, algún hito o nada).
  SELECT a.cita_id,
         CASE WHEN a.es_cancelada THEN 'Cancelada'
              WHEN a.es_ausencia THEN 'No asistió'
              WHEN a.es_atencion OR (NOT a.es_cerrada AND c.es_atendida) THEN 'Atendida'
              WHEN a.es_asistencia OR (NOT a.es_cerrada AND a.ultimo_hito_en IS NOT NULL) THEN 'Llegó, sin consulta'
              ELSE 'Reservada' END AS resultado
  FROM gold.agendamiento_medico.asistencia_citas AS a
  JOIN gold.agendamiento_medico.fact_citas AS c ON c.cita_id = a.cita_id
), recorrido AS (
  SELECT correlation_id, c.cita_id, c.afiliacion_id, c.sede, c.especialidad, c.profesional_id,
         a.atencion_id, a.encuentro_id, c.reserva_at, c.llegada_at, a.triaje_at, a.refraccion_at, a.consulta_at,
         c.cancelacion_at, c.ausencia_at, coalesce(c.reprogramaciones, 0) AS reprogramaciones,
         coalesce(c.eventos_cita, 0) + coalesce(a.eventos_atencion, 0) AS eventos,
         greatest(c.ultimo_mensaje_at, a.ultimo_mensaje_at) AS ultimo_mensaje_at,
         -- Como en la regla, la cancelación manda. Un triaje o una refracción también muestran que llegó.
         CASE WHEN c.cancelacion_at IS NOT NULL THEN 'Cancelada'
              WHEN a.consulta_at IS NOT NULL THEN 'Atendida'
              WHEN c.ausencia_at IS NOT NULL THEN 'No asistió'
              WHEN coalesce(c.llegada_at, a.triaje_at, a.refraccion_at) IS NOT NULL THEN 'Llegó, sin consulta'
              ELSE 'Reservada' END AS resultado
  FROM cita AS c
  FULL OUTER JOIN atencion AS a USING (correlation_id)
)
SELECT r.correlation_id AS correlacion_id, r.cita_id, r.afiliacion_id, r.sede, r.especialidad, r.profesional_id,
       r.atencion_id, r.encuentro_id, s.fecha_programada AS fecha_cita, s.estado_cita AS estado_sgh,
       r.resultado, g.resultado AS resultado_sgh, r.reserva_at, r.llegada_at, r.triaje_at, r.refraccion_at,
       r.consulta_at, r.cancelacion_at, r.ausencia_at, r.reprogramaciones, p.pago_at, p.pago_at IS NOT NULL AS pago_en_caja,
       CASE WHEN r.triaje_at >= r.llegada_at THEN timestampdiff(MINUTE, r.llegada_at, r.triaje_at) END AS minutos_llegada_a_triaje,
       CASE WHEN r.consulta_at >= r.llegada_at THEN timestampdiff(MINUTE, r.llegada_at, r.consulta_at) END AS minutos_llegada_a_consulta,
       CASE WHEN r.consulta_at >= r.triaje_at THEN timestampdiff(MINUTE, r.triaje_at, r.consulta_at) END AS minutos_triaje_a_consulta,
       s.cita_id IS NOT NULL AS existe_en_sgh,
       coalesce(r.resultado = g.resultado, FALSE) AS coincide_con_sgh,
       r.eventos, r.ultimo_mensaje_at, TRUE AS es_simulado
FROM recorrido AS r
LEFT JOIN gold.agendamiento_medico.fact_citas AS s ON s.cita_id = r.cita_id
LEFT JOIN regla AS g ON g.cita_id = r.cita_id
LEFT JOIN pagos AS p ON p.cita_id = r.cita_id;
