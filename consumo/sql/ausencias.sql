-- Consultas del dashboard ausencias. Cada una empieza con '-- @dataset <nombre>: <título>'.

-- @dataset ds_au_anticipacion: Ausencias · por anticipación
-- Tasa de ausencia según los días entre la reserva y la cita. Mismas citas que ds_au_kpis.
WITH periodo AS (
  SELECT GREATEST(CAST(:fechas.min AS DATE), DATE'2026-08-01') AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), citas AS (
  SELECT c.cita_id, c.afiliacion_id, c.fecha_programada, COALESCE(c.especialidad, 'Sin especialidad') AS especialidad,
         c.dias_anticipacion, CASE WHEN c.es_ausencia THEN 1 ELSE 0 END AS ausencia
  FROM gold.agendamiento_medico.asistencia_citas c CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
  WHERE c.es_cerrada AND NOT c.es_cancelada AND c.fecha_programada >= periodo.ini AND c.fecha_programada < periodo.fin
    AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT CASE WHEN dias_anticipacion <= 0 THEN '1 Mismo día' WHEN dias_anticipacion <= 2 THEN '2 1 a 2 días'
            WHEN dias_anticipacion <= 7 THEN '3 3 a 7 días' ELSE '4 Más de 7 días' END AS anticipacion,
       AVG(ausencia) AS tasa_ausencia
FROM citas GROUP BY ALL

-- @dataset ds_au_historial: Ausencias · por historial
-- Tasa de ausencia según el historial del paciente: la fila de la feature table vigente el día de la cita.
-- Mismas citas que ds_au_kpis.
WITH periodo AS (
  SELECT GREATEST(CAST(:fechas.min AS DATE), DATE'2026-08-01') AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), citas AS (
  SELECT c.cita_id, c.afiliacion_id, c.fecha_programada, COALESCE(c.especialidad, 'Sin especialidad') AS especialidad,
         c.dias_anticipacion, CASE WHEN c.es_ausencia THEN 1 ELSE 0 END AS ausencia
  FROM gold.agendamiento_medico.asistencia_citas c CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
  WHERE c.es_cerrada AND NOT c.es_cancelada AND c.fecha_programada >= periodo.ini AND c.fecha_programada < periodo.fin
    AND (:sede = 'Todas' OR s.nombre = :sede)
), con_historial AS (
  SELECT c.*, f.citas_previas, f.ausencias_previas
  FROM citas c
  LEFT JOIN gold.agendamiento_medico.features_asistencia_paciente f
    ON f.afiliacion_id = c.afiliacion_id AND f.fecha_corte <= c.fecha_programada
  QUALIFY ROW_NUMBER() OVER (PARTITION BY c.cita_id ORDER BY f.fecha_corte DESC NULLS LAST) = 1
)
SELECT CASE WHEN COALESCE(citas_previas, 0) = 0 THEN '1 Sin citas previas'
            WHEN ausencias_previas = 0 THEN '2 Nunca faltó' ELSE '3 Ya faltó' END AS historial,
       AVG(ausencia) AS tasa_ausencia
FROM con_historial GROUP BY ALL

-- @dataset ds_au_kpis: Ausencias · indicadores
-- Citas cerradas y no canceladas de gold.agendamiento_medico.asistencia_citas, desde el 1 de agosto de 2026: antes la
-- historia es generada (copia días reales) y la primera semana de SGH no registraba bien las atenciones. Ausencia =
-- sin triaje, refracción, consulta ni cobro sin anular de la cuenta de la cita: la regla única de Gold
-- (lakehouse/transformations/gold/sql/features.sql). Las demás consultas ds_au_* usan las mismas citas.
WITH periodo AS (
  SELECT GREATEST(CAST(:fechas.min AS DATE), DATE'2026-08-01') AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), citas AS (
  SELECT c.cita_id, c.afiliacion_id, c.fecha_programada, COALESCE(c.especialidad, 'Sin especialidad') AS especialidad,
         c.dias_anticipacion, CASE WHEN c.es_ausencia THEN 1 ELSE 0 END AS ausencia
  FROM gold.agendamiento_medico.asistencia_citas c CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
  WHERE c.es_cerrada AND NOT c.es_cancelada AND c.fecha_programada >= periodo.ini AND c.fecha_programada < periodo.fin
    AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT COUNT(*) AS citas, SUM(ausencia) AS ausencias, AVG(ausencia) AS tasa_ausencia,
       AVG(CASE WHEN dias_anticipacion <= 0 THEN 1 ELSE 0 END) AS reservadas_mismo_dia
FROM citas

-- @dataset ds_au_mes: Ausencias · por mes
-- Tasa de ausencia por mes de la cita. Mismas citas que ds_au_kpis.
WITH periodo AS (
  SELECT GREATEST(CAST(:fechas.min AS DATE), DATE'2026-08-01') AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), citas AS (
  SELECT c.cita_id, c.afiliacion_id, c.fecha_programada, COALESCE(c.especialidad, 'Sin especialidad') AS especialidad,
         c.dias_anticipacion, CASE WHEN c.es_ausencia THEN 1 ELSE 0 END AS ausencia
  FROM gold.agendamiento_medico.asistencia_citas c CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
  WHERE c.es_cerrada AND NOT c.es_cancelada AND c.fecha_programada >= periodo.ini AND c.fecha_programada < periodo.fin
    AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT trunc(fecha_programada, 'MM') AS mes, AVG(ausencia) AS tasa_ausencia
FROM citas GROUP BY ALL

-- @dataset ds_au_servicio: Ausencias · por servicio
-- Tasa de ausencia de los 6 servicios con más citas; el resto va en Otros servicios. Mismas citas que ds_au_kpis.
WITH periodo AS (
  SELECT GREATEST(CAST(:fechas.min AS DATE), DATE'2026-08-01') AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), citas AS (
  SELECT c.cita_id, c.afiliacion_id, c.fecha_programada, COALESCE(c.especialidad, 'Sin especialidad') AS especialidad,
         c.dias_anticipacion, CASE WHEN c.es_ausencia THEN 1 ELSE 0 END AS ausencia
  FROM gold.agendamiento_medico.asistencia_citas c CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
  WHERE c.es_cerrada AND NOT c.es_cancelada AND c.fecha_programada >= periodo.ini AND c.fecha_programada < periodo.fin
    AND (:sede = 'Todas' OR s.nombre = :sede)
), principales AS (
  SELECT especialidad FROM citas GROUP BY especialidad ORDER BY COUNT(*) DESC LIMIT 6
)
SELECT CASE WHEN p.especialidad IS NOT NULL THEN c.especialidad ELSE 'Otros servicios' END AS servicio,
       AVG(c.ausencia) AS tasa_ausencia
FROM citas c LEFT JOIN principales p ON p.especialidad = c.especialidad
GROUP BY ALL

-- @dataset ds_opt_sedes: Sedes
SELECT 'Todas' AS sede UNION ALL SELECT nombre FROM gold.configuracion.dim_sede
