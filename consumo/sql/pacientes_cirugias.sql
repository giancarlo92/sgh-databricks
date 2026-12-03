-- Consultas del dashboard pacientes_cirugias. Cada una empieza con '-- @dataset <nombre>: <título>'.

-- @dataset ds_cir_cirujanos: Cirugías · por cirujano
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), realizadas AS (
  SELECT r.*
  FROM gold.centro_quirurgico.cirugias_realizadas r CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = r.sede_id
  WHERE r.activo AND r.fecha_realizada >= periodo.ini AND r.fecha_realizada < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT COALESCE(d.nombre, 'Sin nombre') AS cirujano, COUNT(*) AS cirugias
FROM realizadas r LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = r.cirujano_id
GROUP BY ALL ORDER BY cirugias DESC LIMIT 10

-- @dataset ds_cir_dias: Cirugías · por día
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), realizadas AS (
  SELECT r.*
  FROM gold.centro_quirurgico.cirugias_realizadas r CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = r.sede_id
  WHERE r.activo AND r.fecha_realizada >= periodo.ini AND r.fecha_realizada < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT element_at(array('1 Lun', '2 Mar', '3 Mié', '4 Jue', '5 Vie', '6 Sáb', '7 Dom'), weekday(fecha_realizada) + 1) AS dia, COUNT(*) AS cirugias
FROM realizadas GROUP BY ALL

-- @dataset ds_cir_kpis: Cirugías · indicadores
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), programadas AS (
  SELECT p.*
  FROM gold.centro_quirurgico.cirugias_programadas p CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = p.sede_id
  WHERE p.activo AND p.fecha_programada >= periodo.ini AND p.fecha_programada < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
), realizadas AS (
  SELECT r.*
  FROM gold.centro_quirurgico.cirugias_realizadas r CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = r.sede_id
  WHERE r.activo AND r.fecha_realizada >= periodo.ini AND r.fecha_realizada < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT (SELECT COUNT(*) FROM programadas) AS programadas,
       (SELECT COUNT(*) FROM realizadas) AS realizadas,
       (SELECT COALESCE(try_divide(COUNT_IF(tiene_parte_realizado), COUNT(*)), 0) FROM programadas) AS porcentaje,
       (SELECT COALESCE(percentile_approx(duracion_minutos, 0.5), 0) FROM realizadas WHERE duracion_minutos > 0) AS duracion

-- @dataset ds_cir_mes: Cirugías · por mes
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), programadas AS (
  SELECT p.*
  FROM gold.centro_quirurgico.cirugias_programadas p CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = p.sede_id
  WHERE p.activo AND p.fecha_programada >= periodo.ini AND p.fecha_programada < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
), realizadas AS (
  SELECT r.*
  FROM gold.centro_quirurgico.cirugias_realizadas r CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = r.sede_id
  WHERE r.activo AND r.fecha_realizada >= periodo.ini AND r.fecha_realizada < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT trunc(fecha_programada, 'MM') AS mes, 'Programadas' AS serie, COUNT(*) AS cirugias FROM programadas GROUP BY ALL
UNION ALL
SELECT trunc(fecha_realizada, 'MM'), 'Realizadas', COUNT(*) FROM realizadas GROUP BY ALL

-- @dataset ds_opt_sedes: Sedes
SELECT 'Todas' AS sede UNION ALL SELECT nombre FROM gold.configuracion.dim_sede

-- @dataset ds_pac_edad: Pacientes · por edad
-- Altas del rango con los datos del paciente.
-- Edad al momento del alta. El número delante ordena los grupos.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), altas AS (
  SELECT a.afiliacion_id, a.fecha_alta, p.sexo, p.fecha_nacimiento
  FROM gold.admision.fact_altas_afiliacion a CROSS JOIN periodo
  LEFT JOIN gold.admision.dim_paciente p ON p.afiliacion_id = a.afiliacion_id
  WHERE a.fecha_alta >= periodo.ini AND a.fecha_alta < periodo.fin
), edades AS (
  SELECT floor(months_between(fecha_alta, fecha_nacimiento) / 12) AS edad FROM altas
)
SELECT CASE WHEN edad IS NULL OR edad < 0 THEN '9 Sin dato'
            WHEN edad < 18 THEN '1 0-17' WHEN edad < 40 THEN '2 18-39' WHEN edad < 60 THEN '3 40-59'
            WHEN edad < 75 THEN '4 60-74' ELSE '5 75 o más' END AS grupo,
       COUNT(*) AS pacientes
FROM edades GROUP BY ALL

-- @dataset ds_pac_kpis: Pacientes · indicadores
-- Altas del rango con los datos del paciente.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), altas AS (
  SELECT a.afiliacion_id, a.fecha_alta, p.sexo, p.fecha_nacimiento
  FROM gold.admision.fact_altas_afiliacion a CROSS JOIN periodo
  LEFT JOIN gold.admision.dim_paciente p ON p.afiliacion_id = a.afiliacion_id
  WHERE a.fecha_alta >= periodo.ini AND a.fecha_alta < periodo.fin
)
SELECT COUNT(*) AS pacientes_nuevos,
       -- Sobre los pacientes con sexo registrado: los migrados en mayo llegaron sin ese dato.
       try_divide(COUNT_IF(sexo = 'Femenino'), COUNT_IF(sexo IN ('Femenino', 'Masculino'))) AS mujeres,
       percentile_approx(floor(months_between(fecha_alta, fecha_nacimiento) / 12), 0.5) AS edad_mediana
FROM altas

-- @dataset ds_pac_mes: Pacientes · nuevos por mes
-- Altas del rango con los datos del paciente.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), altas AS (
  SELECT a.afiliacion_id, a.fecha_alta, p.sexo, p.fecha_nacimiento
  FROM gold.admision.fact_altas_afiliacion a CROSS JOIN periodo
  LEFT JOIN gold.admision.dim_paciente p ON p.afiliacion_id = a.afiliacion_id
  WHERE a.fecha_alta >= periodo.ini AND a.fecha_alta < periodo.fin
)
SELECT trunc(fecha_alta, 'MM') AS mes, COUNT(*) AS pacientes_nuevos FROM altas GROUP BY ALL

-- @dataset ds_pac_sexo: Pacientes · por sexo
-- Altas del rango con los datos del paciente.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), altas AS (
  SELECT a.afiliacion_id, a.fecha_alta, p.sexo, p.fecha_nacimiento
  FROM gold.admision.fact_altas_afiliacion a CROSS JOIN periodo
  LEFT JOIN gold.admision.dim_paciente p ON p.afiliacion_id = a.afiliacion_id
  WHERE a.fecha_alta >= periodo.ini AND a.fecha_alta < periodo.fin
)
SELECT COALESCE(sexo, 'Sin dato') AS sexo, COUNT(*) AS pacientes FROM altas GROUP BY ALL
