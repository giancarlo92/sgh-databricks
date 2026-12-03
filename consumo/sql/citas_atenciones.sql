-- Consultas del dashboard citas_atenciones. Cada una empieza con '-- @dataset <nombre>: <título>'.

-- @dataset ds_ag_especialidades: Agenda · por especialidad
-- Solo cupos anteriores al último día en que se registraron citas: los posteriores aún no se reservan.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), ultima_reserva AS (
  SELECT CAST(from_utc_timestamp(MAX(cita_creada_en), 'America/Lima') AS DATE) AS dia FROM gold.agendamiento_medico.fact_citas
), cupos AS (
  SELECT c.*
  FROM gold.agendamiento_medico.capacidad_medica c CROSS JOIN periodo CROSS JOIN ultima_reserva
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
  WHERE c.fecha_programada >= periodo.ini AND c.fecha_programada < periodo.fin AND c.fecha_programada < ultima_reserva.dia AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:especialidad = 'Todas' OR c.especialidad = :especialidad)
), principales AS (
  SELECT especialidad_id FROM cupos GROUP BY especialidad_id ORDER BY COUNT(*) DESC LIMIT 8
)
SELECT COALESCE(c.especialidad, 'Sin especialidad') AS especialidad,
       try_divide(COUNT_IF(c.es_ocupado), COUNT(*)) AS ocupacion
FROM cupos c JOIN principales USING (especialidad_id)
GROUP BY ALL

-- @dataset ds_ag_kpis: Agenda · indicadores
-- Solo cupos anteriores al último día en que se registraron citas: los posteriores aún no se reservan.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), ultima_reserva AS (
  SELECT CAST(from_utc_timestamp(MAX(cita_creada_en), 'America/Lima') AS DATE) AS dia FROM gold.agendamiento_medico.fact_citas
), cupos AS (
  SELECT c.*
  FROM gold.agendamiento_medico.capacidad_medica c CROSS JOIN periodo CROSS JOIN ultima_reserva
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
  WHERE c.fecha_programada >= periodo.ini AND c.fecha_programada < periodo.fin AND c.fecha_programada < ultima_reserva.dia AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:especialidad = 'Todas' OR c.especialidad = :especialidad)
)
SELECT COUNT(*) AS cupos, COUNT_IF(es_ocupado) AS ocupados, try_divide(COUNT_IF(es_ocupado), COUNT(*)) AS ocupacion,
       COUNT_IF(NOT es_ocupado) AS libres, COUNT_IF(es_sobreocupado) AS sobreocupados
FROM cupos

-- @dataset ds_ag_profesionales: Agenda · por profesional
-- Solo cupos anteriores al último día en que se registraron citas: los posteriores aún no se reservan.
-- Los 10 profesionales con más cupos ofrecidos.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), ultima_reserva AS (
  SELECT CAST(from_utc_timestamp(MAX(cita_creada_en), 'America/Lima') AS DATE) AS dia FROM gold.agendamiento_medico.fact_citas
), cupos AS (
  SELECT c.*
  FROM gold.agendamiento_medico.capacidad_medica c CROSS JOIN periodo CROSS JOIN ultima_reserva
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
  WHERE c.fecha_programada >= periodo.ini AND c.fecha_programada < periodo.fin AND c.fecha_programada < ultima_reserva.dia AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:especialidad = 'Todas' OR c.especialidad = :especialidad)
), principales AS (
  SELECT profesional_id FROM cupos GROUP BY profesional_id ORDER BY COUNT(*) DESC LIMIT 10
)
SELECT COALESCE(d.nombre, 'Sin nombre') AS profesional,
       CASE WHEN c.es_ocupado THEN 'Ocupados' ELSE 'Libres' END AS estado, COUNT(*) AS cupos
FROM cupos c JOIN principales USING (profesional_id)
LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = c.profesional_id
GROUP BY ALL

-- @dataset ds_ag_semana: Agenda · ocupación semanal
-- Solo cupos anteriores al último día en que se registraron citas: los posteriores aún no se reservan.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), ultima_reserva AS (
  SELECT CAST(from_utc_timestamp(MAX(cita_creada_en), 'America/Lima') AS DATE) AS dia FROM gold.agendamiento_medico.fact_citas
), cupos AS (
  SELECT c.*
  FROM gold.agendamiento_medico.capacidad_medica c CROSS JOIN periodo CROSS JOIN ultima_reserva
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
  WHERE c.fecha_programada >= periodo.ini AND c.fecha_programada < periodo.fin AND c.fecha_programada < ultima_reserva.dia AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:especialidad = 'Todas' OR c.especialidad = :especialidad)
)
SELECT CAST(date_trunc('WEEK', fecha_programada) AS DATE) AS semana,
       try_divide(COUNT_IF(es_ocupado), COUNT(*)) AS ocupacion
FROM cupos GROUP BY ALL

-- @dataset ds_at_diagnosticos: Atenciones · diagnósticos
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
)
SELECT concat(a.codigo, ' · ', left(max(a.descripcion), 38)) AS diagnostico, COUNT(*) AS registros
FROM gold.atenciones.fact_actividad_clinica a CROSS JOIN periodo
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = a.sede_id
WHERE a.es_atencion_activa AND a.tipo_actividad = 'diagnostico'
  AND a.fecha_operativa >= periodo.ini AND a.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
GROUP BY a.codigo
ORDER BY registros DESC, a.codigo
LIMIT 5

-- @dataset ds_at_especialidades: Atenciones · por especialidad
-- Atenciones admitidas por especialidad y su estado en la bandeja de SGH.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), atenciones AS (
  SELECT a.atencion_id, a.especialidad_id, a.especialidad, COALESCE(a.estado_bandeja, 'Pendiente') AS estado
  FROM gold.atenciones.flujo_atenciones a CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = a.sede_id
  WHERE a.es_atencion_activa AND a.especialidad_id IS NOT NULL
    AND a.fecha_admision >= periodo.ini AND a.fecha_admision < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
), principales AS (
  SELECT especialidad_id FROM atenciones GROUP BY especialidad_id
  ORDER BY COUNT(*) DESC, especialidad_id LIMIT 8
)
SELECT a.especialidad, a.estado, COUNT(DISTINCT a.atencion_id) AS atenciones
FROM atenciones a JOIN principales USING (especialidad_id)
GROUP BY ALL

-- @dataset ds_at_motivos: Atenciones · motivo de consulta
-- Consultas con motivo escrito en la anamnesis, por el motivo principal que clasificó ai_classify
-- (gold.atenciones.motivos_consulta). Cada anamnesis cuenta una vez si su encuentro tiene una atención
-- admitida en el rango y la sede.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), encuentros AS (
  SELECT DISTINCT a.encuentro_id
  FROM gold.atenciones.flujo_atenciones a CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = a.sede_id
  WHERE a.es_atencion_activa
    AND a.fecha_admision >= periodo.ini AND a.fecha_admision < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT m.categoria AS motivo, COUNT(DISTINCT m.anamnesis_id) AS consultas
FROM gold.atenciones.motivos_consulta m
JOIN encuentros e ON e.encuentro_id = m.encuentro_id
WHERE m.categoria IS NOT NULL
GROUP BY m.categoria

-- @dataset ds_at_procedimientos: Atenciones · procedimientos
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
)
SELECT concat(a.codigo, ' · ', left(max(a.descripcion), 38)) AS procedimiento, COUNT(*) AS registros
FROM gold.atenciones.fact_actividad_clinica a CROSS JOIN periodo
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = a.sede_id
WHERE a.es_atencion_activa AND a.tipo_actividad = 'procedimiento'
  AND a.fecha_operativa >= periodo.ini AND a.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
GROUP BY a.codigo
ORDER BY registros DESC, a.codigo
LIMIT 5

-- @dataset ds_at_profesionales: Atenciones · por profesional
-- Participación de cada profesional en las atenciones admitidas del rango:
-- consulta médica, triaje y refracción. Incluye médicos, tecnólogos y demás profesiones.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), atenciones AS (
  SELECT a.encuentro_id
  FROM gold.atenciones.flujo_atenciones a CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = a.sede_id
  WHERE a.es_atencion_activa AND a.encuentro_id IS NOT NULL
    AND a.fecha_admision >= periodo.ini AND a.fecha_admision < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
), participacion AS (
  SELECT encuentro_id, rol, profesional_id AS usuario FROM gold.atenciones.participacion_encuentro
), conteo AS (
  SELECT p.usuario, p.rol, COUNT(DISTINCT p.encuentro_id) AS atenciones
  FROM participacion p JOIN atenciones a USING (encuentro_id)
  WHERE p.usuario IS NOT NULL
  GROUP BY ALL
), principales AS (
  SELECT usuario FROM conteo GROUP BY usuario
  ORDER BY SUM(atenciones) DESC, usuario LIMIT 8
)
SELECT concat(COALESCE(d.nombre, 'Sin nombre'), ' · ', COALESCE(initcap(lower(d.profesion)), 'Sin profesión')) AS profesional,
       c.rol, c.atenciones
FROM conteo c JOIN principales USING (usuario)
LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = c.usuario

-- @dataset ds_citas_kpis: Citas · indicadores
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), citas AS (
  SELECT c.*
  FROM gold.agendamiento_medico.fact_citas c CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
  WHERE c.fecha_programada >= periodo.ini AND c.fecha_programada < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT COUNT_IF(es_citada) AS citados,
       COUNT_IF(es_citada AND es_atendida) AS atendidos,
       try_divide(COUNT_IF(es_citada AND es_atendida), COUNT_IF(es_citada)) AS tasa_atencion,
       COUNT_IF(es_citada AND es_cancelada) AS canceladas,
       COUNT_IF(es_citada AND es_reprogramada) AS reprogramadas
FROM citas

-- @dataset ds_citas_perdidas: Citas · perdidas por día
-- Suma de todas las citas canceladas y reprogramadas de cada día de la semana dentro del rango.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), citas AS (
  SELECT c.*
  FROM gold.agendamiento_medico.fact_citas c CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
  WHERE c.fecha_programada >= periodo.ini AND c.fecha_programada < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT element_at(array('1 Lun', '2 Mar', '3 Mié', '4 Jue', '5 Vie', '6 Sáb', '7 Dom'), weekday(fecha_programada) + 1) AS dia, 'Canceladas' AS tipo, COUNT_IF(es_cancelada) AS citas
FROM citas WHERE es_citada GROUP BY ALL
UNION ALL
SELECT element_at(array('1 Lun', '2 Mar', '3 Mié', '4 Jue', '5 Vie', '6 Sáb', '7 Dom'), weekday(fecha_programada) + 1), 'Reprogramadas', COUNT_IF(es_reprogramada)
FROM citas WHERE es_citada GROUP BY ALL

-- @dataset ds_citas_semana: Citas · citados vs. atendidos
-- Semanas que empiezan el lunes, recortadas al rango elegido.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), citas AS (
  SELECT c.*
  FROM gold.agendamiento_medico.fact_citas c CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
  WHERE c.fecha_programada >= periodo.ini AND c.fecha_programada < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
), semanas AS (
  SELECT GREATEST(CAST(date_trunc('WEEK', c.fecha_programada) AS DATE), periodo.ini) AS semana,
         c.es_citada, c.es_atendida
  FROM citas c CROSS JOIN periodo
)
SELECT semana, serie, COUNT(*) AS citas
FROM semanas
LATERAL VIEW explode(array(
  CASE WHEN es_citada THEN 'Citados' END,
  CASE WHEN es_citada AND es_atendida THEN 'Atendidos' END)) series AS serie
WHERE serie IS NOT NULL
GROUP BY ALL

-- @dataset ds_opt_especialidades: Especialidades
SELECT 'Todas' AS especialidad UNION ALL
SELECT DISTINCT especialidad FROM gold.agendamiento_medico.capacidad_medica WHERE especialidad IS NOT NULL

-- @dataset ds_opt_sedes: Sedes
SELECT 'Todas' AS sede UNION ALL SELECT nombre FROM gold.configuracion.dim_sede
