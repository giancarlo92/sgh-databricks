-- Conjunto de entrenamiento point-in-time para anticipar ausencias. Una fila por cita cerrada y no cancelada, con su
-- resultado (es_ausencia), datos de la propia cita y las features del paciente que se conocían antes de esa cita.
-- La búsqueda AS OF toma, por cita, la fila de la feature table con la fecha_corte más reciente <= fecha de la cita.
-- Cada cita entra al historial el día siguiente a su cierre, así que las features solo suman citas cerradas antes
-- del día de la cita: nunca la misma cita, ni otras del mismo día, ni posteriores. Sin historial, los conteos son 0.
-- Ausencia y cierre salen de gold.agendamiento_medico.asistencia_citas (sql/features.sql). :desde y :hasta filtran la
-- fecha programada; vacíos = todas.
WITH citas AS (
  SELECT
    cita.cita_id,
    cita.afiliacion_id,
    cita.fecha_programada,
    cita.sede_id,
    cita.especialidad_id,
    cita.especialidad,
    cita.profesional_id,
    weekday(cita.fecha_programada) + 1 AS dia_iso,
    hour(from_utc_timestamp(cita.inicio_programado, 'America/Lima')) AS hora_cita,
    resultado.dias_anticipacion,
    resultado.es_ausencia
  FROM gold.agendamiento_medico.asistencia_citas resultado
  INNER JOIN gold.agendamiento_medico.fact_citas cita ON cita.cita_id = resultado.cita_id
  WHERE resultado.es_cerrada AND NOT resultado.es_cancelada
    AND (:desde IS NULL OR cita.fecha_programada >= :desde)
    AND (:hasta IS NULL OR cita.fecha_programada <= :hasta)
)
SELECT
  cita.*,
  feature.fecha_corte AS features_validas_desde,
  COALESCE(feature.citas_previas, 0) AS citas_previas,
  COALESCE(feature.asistencias_previas, 0) AS asistencias_previas,
  COALESCE(feature.atenciones_previas, 0) AS atenciones_previas,
  COALESCE(feature.ausencias_previas, 0) AS ausencias_previas,
  COALESCE(feature.cancelaciones_previas, 0) AS cancelaciones_previas,
  feature.tasa_ausencia_previa,
  datediff(cita.fecha_programada, feature.fecha_ultima_cita) AS dias_desde_ultima_cita,
  datediff(cita.fecha_programada, feature.fecha_ultima_atencion) AS dias_desde_ultima_atencion,
  datediff(cita.fecha_programada, feature.fecha_ultima_ausencia) AS dias_desde_ultima_ausencia
FROM citas cita
LEFT JOIN gold.agendamiento_medico.features_asistencia_paciente feature
  ON feature.afiliacion_id = cita.afiliacion_id
 AND feature.fecha_corte <= cita.fecha_programada
QUALIFY ROW_NUMBER() OVER (PARTITION BY cita.cita_id ORDER BY feature.fecha_corte DESC NULLS LAST) = 1
ORDER BY cita.fecha_programada, cita.cita_id;
