-- Consultas del dashboard eventos. Cada una empieza con '-- @dataset <nombre>: <título>'.
-- Leen gold.eventos.recorrido_citas (una fila por cita que llegó por el flujo de eventos). El filtro Fechas es la
-- fecha real de la cita. Los nombres salen de dim_paciente y dim_profesional al consultar, con la máscara del rol.

-- @dataset ds_ev_kpis: Recorrido · indicadores
-- Llegaron: la llegada o cualquier paso de la atención. Coincide: el resultado de los eventos es el de la regla de
-- asistencia de Gold (vino si tuvo triaje, refracción, consulta o un cobro sin anular).
SELECT COUNT(*) AS citas,
       COUNT_IF(coalesce(llegada_at, triaje_at, refraccion_at, consulta_at) IS NOT NULL) AS llegaron,
       COUNT_IF(resultado = 'No asistió') AS no_asistieron,
       percentile_approx(minutos_llegada_a_triaje, 0.5) AS espera_triaje,
       percentile_approx(minutos_llegada_a_consulta, 0.5) AS espera_consulta,
       try_divide(COUNT_IF(coincide_con_sgh), COUNT(*)) AS coincide
FROM gold.eventos.recorrido_citas
WHERE fecha_cita BETWEEN :fechas.min AND :fechas.max AND (:sede = 'Todas' OR sede = :sede)

-- @dataset ds_ev_recorrido: Recorrido · pasos del paciente
-- Cada paso es parte del anterior: reservaron, llegaron (la llegada o cualquier paso de la atención) y terminaron la
-- consulta. Llegaron y Terminaron la consulta se parten en con triaje y sin triaje registrado: varios servicios (OCT,
-- retina, procedimientos) no registran el triaje en SGH y hay consultas sin triaje. El triaje no es un paso aparte
-- para que ningún paso supere al anterior.
SELECT paso, triaje, pacientes
FROM (
  SELECT COUNT(*) AS reservaron,
         COUNT_IF(llego AND triaje_at IS NOT NULL) AS llegaron_con_triaje,
         COUNT_IF(llego AND triaje_at IS NULL) AS llegaron_sin_triaje,
         COUNT_IF(consulta_at IS NOT NULL AND triaje_at IS NOT NULL) AS consulta_con_triaje,
         COUNT_IF(consulta_at IS NOT NULL AND triaje_at IS NULL) AS consulta_sin_triaje
  FROM (SELECT *, coalesce(llegada_at, triaje_at, refraccion_at, consulta_at) IS NOT NULL AS llego
        FROM gold.eventos.recorrido_citas
        WHERE fecha_cita BETWEEN :fechas.min AND :fechas.max AND (:sede = 'Todas' OR sede = :sede))
)
LATERAL VIEW stack(5,
  '1 Reservaron', 'Reservaron', reservaron,
  '2 Llegaron', 'Con triaje', llegaron_con_triaje,
  '2 Llegaron', 'Sin triaje registrado', llegaron_sin_triaje,
  '3 Terminaron la consulta', 'Con triaje', consulta_con_triaje,
  '3 Terminaron la consulta', 'Sin triaje registrado', consulta_sin_triaje
) pasos AS paso, triaje, pacientes

-- @dataset ds_ev_resultado: Recorrido · cómo terminan las citas
SELECT resultado, COUNT(*) AS citas
FROM gold.eventos.recorrido_citas
WHERE fecha_cita BETWEEN :fechas.min AND :fechas.max AND (:sede = 'Todas' OR sede = :sede)
GROUP BY resultado

-- @dataset ds_ev_dias: Recorrido · citas por día
SELECT fecha_cita AS fecha, resultado, COUNT(*) AS citas
FROM gold.eventos.recorrido_citas
WHERE fecha_cita BETWEEN :fechas.min AND :fechas.max AND (:sede = 'Todas' OR sede = :sede)
GROUP BY ALL

-- @dataset ds_ev_espera_sede: Recorrido · espera por sede
-- Mediana de cada tramo: de la llegada al triaje y del triaje a la consulta.
SELECT sede, tramo, minutos
FROM (
  SELECT sede, percentile_approx(minutos_llegada_a_triaje, 0.5) AS hasta_triaje,
         percentile_approx(minutos_triaje_a_consulta, 0.5) AS hasta_consulta
  FROM gold.eventos.recorrido_citas
  WHERE fecha_cita BETWEEN :fechas.min AND :fechas.max AND (:sede = 'Todas' OR sede = :sede)
    AND consulta_at IS NOT NULL
  GROUP BY sede
)
LATERAL VIEW stack(2, '1 Hasta el triaje', hasta_triaje, '2 Del triaje a la consulta', hasta_consulta) t AS tramo, minutos

-- @dataset ds_ev_pacientes: Pacientes · últimas citas
SELECT r.fecha_cita AS fecha, r.sede, p.paciente, m.nombre AS medico,
       coalesce(date_format(from_utc_timestamp(r.llegada_at, 'America/Lima'), 'HH:mm'), '—') AS llego,
       coalesce(date_format(from_utc_timestamp(r.triaje_at, 'America/Lima'), 'HH:mm'), '—') AS triaje,
       coalesce(date_format(from_utc_timestamp(r.consulta_at, 'America/Lima'), 'HH:mm'), '—') AS consulta,
       r.resultado, CASE WHEN r.pago_en_caja THEN 'Sí' ELSE 'No' END AS pago,
       r.estado_sgh
FROM gold.eventos.recorrido_citas r
LEFT JOIN gold.admision.dim_paciente p ON p.afiliacion_id = r.afiliacion_id
LEFT JOIN gold.personal.dim_profesional m ON m.profesional_id = r.profesional_id
WHERE r.fecha_cita BETWEEN :fechas.min AND :fechas.max AND (:sede = 'Todas' OR r.sede = :sede)
ORDER BY greatest(r.reserva_at, r.llegada_at, r.triaje_at, r.consulta_at, r.cancelacion_at, r.ausencia_at) DESC
LIMIT 300

-- @dataset ds_opt_sedes: Sedes
SELECT 'Todas' AS sede UNION ALL SELECT nombre FROM gold.configuracion.dim_sede
