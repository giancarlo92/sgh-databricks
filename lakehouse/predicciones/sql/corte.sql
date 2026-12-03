-- Fecha de corte del pronóstico: último día con actividad registrada.
-- Las citas creadas marcan hasta dónde llegó la extracción (las agendadas a futuro aún no son reales).
-- Si caja registró un día posterior, manda caja.
SELECT GREATEST(
  LEAST(
    (SELECT CAST(MAX(cita_creada_en) AS DATE) FROM gold.agendamiento_medico.fact_citas),
    current_date() - 1
  ),
  (SELECT MAX(fecha_operativa) FROM gold.economia.fact_movimientos_caja WHERE es_movimiento_arqueo)
) AS fecha_corte
