-- :desde y :hasta son fechas de admisión inclusivas. :sede_id admite NULL.
-- El corte y la sede se aplican antes de elegir la última fecha de cada condición.
WITH terminos(condicion) AS (
  SELECT * FROM VALUES ('catarata'), ('pterigion')
),
diagnosticos AS (
  SELECT
    actividad.afiliacion_id,
    actividad.fecha_admision,
    actividad.ojo,
    actividad.codigo,
    actividad.descripcion_oftalmologica AS descripcion,
    actividad.profesional_id,
    actividad.encuentro_id,
    actividad.actividad_id,
    actividad.sede_cita_actual_id AS sede_id,
    sede.nombre AS sede,
    termino.condicion
  FROM gold.atenciones.fact_actividad_clinica actividad
  CROSS JOIN terminos termino
  LEFT JOIN gold.configuracion.dim_sede sede ON sede.sede_id = actividad.sede_cita_actual_id
  WHERE actividad.tipo_actividad = 'diagnostico'
    AND actividad.es_atencion_activa
    AND actividad.es_afiliacion_activa
    AND actividad.fecha_admision BETWEEN CAST(:desde AS DATE) AND CAST(:hasta AS DATE)
    AND (:sede_id IS NULL OR actividad.sede_cita_actual_id = CAST(:sede_id AS INT))
    AND actividad.codigo NOT LIKE 'Z48%'
    AND actividad.codigo NOT LIKE 'H59%'
    AND translate(lower(actividad.descripcion_oftalmologica), 'áéíóúü', 'aeiouu')
      RLIKE concat('(^|[^a-z])', termino.condicion)
),
ultimos_diagnosticos AS (
  SELECT *
  FROM diagnosticos
  QUALIFY DENSE_RANK() OVER (PARTITION BY afiliacion_id, condicion ORDER BY fecha_admision DESC) = 1
)
SELECT
  afiliacion_id,
  MAX(fecha_admision) AS ultima_atencion,
  sort_array(collect_set(condicion)) AS condiciones,
  MAX(fecha_admision) FILTER (WHERE condicion = 'catarata') AS ultima_fecha_catarata,
  MAX(fecha_admision) FILTER (WHERE condicion = 'pterigion') AS ultima_fecha_pterigion,
  sort_array(collect_set(ojo) FILTER (WHERE condicion = 'catarata')) AS ojos_catarata,
  sort_array(collect_set(ojo) FILTER (WHERE condicion = 'pterigion')) AS ojos_pterigion,
  CASE WHEN COUNT(DISTINCT ojo) > 1 THEN 'AO' ELSE MAX(ojo) END AS ojo,
  sort_array(collect_set(named_struct('codigo', codigo, 'ojo', ojo, 'descripcion', descripcion)))
    AS detalle_diagnosticos,
  CASE
    WHEN COUNT(DISTINCT codigo) = 1 THEN concat(MAX(codigo), ' - ', MAX(descripcion))
    ELSE concat_ws(' / ', sort_array(collect_set(concat(ojo, ': ', codigo, ' - ', descripcion))))
  END AS diagnostico,
  MAX_BY(profesional_id, struct(fecha_admision, encuentro_id, actividad_id))
    FILTER (WHERE profesional_id IS NOT NULL) AS profesional_id,
  sort_array(collect_set(sede_id)) AS sede_ids,
  concat_ws(' / ', sort_array(collect_set(sede))) AS sedes
FROM ultimos_diagnosticos
GROUP BY afiliacion_id
ORDER BY ultima_atencion DESC, afiliacion_id;
