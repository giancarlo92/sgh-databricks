-- Regla de asistencia y feature table. asistencia_citas es el único lugar donde se decide el resultado de cada cita:
-- la leen la feature table, la consulta point-in-time (consultas/features_asistencia_a_fecha.sql) y el dashboard
-- SGH · Ausencias. La verificación de Gold la compara con un recálculo propio.
--
-- Resultado de una cita:
--   cancelada  el estado de SGH es cancelada.
--   pendiente  no se canceló y su día aún no pasa respecto del corte de los datos (el día de la última cita creada).
--   asistencia la atención avanzó (triaje, refracción o consulta registrados) o la cuenta de la cita tiene un cobro
--              con importe y sin anular, también si se pagó al reservar. Cada cuenta es de una sola cita. Varios
--              servicios (OCT, pediatría, retina, procedimientos) no registran triaje ni consulta en SGH: el cobro es
--              lo que muestra que el paciente vino.
--   atencion   la consulta se completó (fact_citas.es_atendida). Es parte de las asistencias: es_asistencia también
--              es verdadero.
--   ausencia   no se canceló, su día ya pasó y no tiene hito ni cobro. SGH no usa el estado «No asistió».
-- Una cita se cierra cuando su día ya pasó respecto del corte. Su fecha de cierre es la mayor entre su fecha programada
-- y la del último hito, la cancelación o, sin hito, el primer cobro: lo registrado días después atrasa la entrada de
-- la cita al historial, nunca la adelanta.
CREATE OR REFRESH MATERIALIZED VIEW gold.agendamiento_medico.asistencia_citas (
  cita_id            INT       NOT NULL COMMENT 'Cita de SGH. Une con fact_citas',
  afiliacion_id      INT                COMMENT 'Paciente de la cita (afiliación)',
  sede_id            INT                COMMENT 'Sede de la cita, la misma de fact_citas. Une con dim_sede',
  especialidad       STRING             COMMENT 'Especialidad o servicio de la cita',
  fecha_programada   DATE               COMMENT 'Día programado de la cita',
  fecha_reserva      DATE               COMMENT 'Día de Lima en que se creó la cita',
  dias_anticipacion  INT                COMMENT 'Días entre la reserva y la cita; 0 si se reservó el mismo día',
  resultado          STRING    NOT NULL COMMENT 'cancelada, pendiente (su día aún no pasa), atencion (consulta completada), asistencia (vino sin consulta completada) o ausencia. Para contar use es_asistencia, es_atencion y es_ausencia',
  es_cerrada         BOOLEAN            COMMENT 'Su día ya pasó respecto del corte de los datos, el día de la última cita creada. Solo las cerradas tienen resultado final',
  es_cancelada       BOOLEAN            COMMENT 'La cita está cancelada en SGH',
  es_asistencia      BOOLEAN            COMMENT 'Cerrada, no cancelada y el paciente vino: triaje, refracción, consulta o cobro sin anular. Incluye las atenciones',
  es_atencion        BOOLEAN            COMMENT 'Cerrada, no cancelada y con la consulta completada (fact_citas.es_atendida)',
  es_ausencia        BOOLEAN            COMMENT 'Cerrada, no cancelada y sin hito ni cobro. Es la forma de contar ausencias: SGH no usa el estado No asistió',
  ultimo_hito_en     TIMESTAMP          COMMENT 'Instante UTC del último triaje, refracción o consulta registrados para la cita',
  fecha_primer_cobro DATE               COMMENT 'Día operativo del primer cobro con importe y sin anular de la cuenta de la cita',
  fecha_cierre       DATE               COMMENT 'Día en que se conoce el resultado de una cita cerrada: la mayor entre su fecha programada y la del último hito, la cancelación o, sin hito, el primer cobro. Vacía si no está cerrada'
)
COMMENT 'Una fila por cita con su resultado de asistencia y su fecha de cierre: la regla que usan la feature table y el dashboard SGH · Ausencias'
AS
WITH corte AS (
  SELECT CAST(from_utc_timestamp(MAX(cita_creada_en), 'America/Lima') AS DATE) AS fecha
  FROM gold.agendamiento_medico.fact_citas
),
hitos AS (
  SELECT
    cita_id,
    MAX(greatest(triaje_registrado_en, refraccion_registrada_en, atencion_registrada_en)) AS ultimo_hito_en
  FROM gold.atenciones.flujo_atenciones
  WHERE es_atencion_activa AND cita_id IS NOT NULL
  GROUP BY cita_id
),
cobros AS (
  -- Cobros de caja con importe, como en Recaudación, cuyo comprobante no se anuló (la anulación es otro movimiento).
  SELECT atencion.cita_id, MIN(caja.fecha_operativa) AS primer_cobro
  FROM gold.atenciones.flujo_atenciones atencion
  INNER JOIN gold.economia.fact_movimientos_caja caja ON caja.cuenta_id = atencion.cuenta_id
  LEFT ANTI JOIN gold.economia.fact_movimientos_caja anulacion
    ON anulacion.tipo_movimiento = 'anulacion' AND anulacion.comprobante_id = caja.comprobante_id
  WHERE atencion.es_atencion_activa AND atencion.cita_id IS NOT NULL
    AND caja.tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota') AND caja.importe_cobrado > 0
  GROUP BY atencion.cita_id
),
citas AS (
  SELECT
    cita.cita_id,
    cita.afiliacion_id,
    cita.sede_id,
    cita.especialidad,
    cita.fecha_programada,
    CAST(from_utc_timestamp(cita.cita_creada_en, 'America/Lima') AS DATE) AS fecha_reserva,
    cita.fecha_programada < corte.fecha AS es_cerrada,
    cita.es_cancelada,
    cita.es_atendida,
    cita.cita_actualizada_en,
    hito.ultimo_hito_en,
    cobro.primer_cobro,
    cobro.cita_id IS NOT NULL AS tiene_cobro
  FROM gold.agendamiento_medico.fact_citas cita
  CROSS JOIN corte
  LEFT JOIN hitos hito ON hito.cita_id = cita.cita_id
  LEFT JOIN cobros cobro ON cobro.cita_id = cita.cita_id
),
resultados AS (
  SELECT
    *,
    es_cerrada AND NOT es_cancelada AND (ultimo_hito_en IS NOT NULL OR tiene_cobro) AS es_asistencia,
    es_cerrada AND NOT es_cancelada AND es_atendida AS es_atencion,
    es_cerrada AND NOT es_cancelada AND ultimo_hito_en IS NULL AND NOT tiene_cobro AS es_ausencia
  FROM citas
)
SELECT
  cita_id,
  afiliacion_id,
  sede_id,
  especialidad,
  fecha_programada,
  fecha_reserva,
  datediff(fecha_programada, fecha_reserva) AS dias_anticipacion,
  CASE
    WHEN es_cancelada THEN 'cancelada'
    WHEN NOT es_cerrada THEN 'pendiente'
    WHEN es_ausencia THEN 'ausencia'
    WHEN es_atencion THEN 'atencion'
    ELSE 'asistencia'
  END AS resultado,
  es_cerrada,
  es_cancelada,
  es_asistencia,
  es_atencion,
  es_ausencia,
  ultimo_hito_en,
  primer_cobro AS fecha_primer_cobro,
  CASE WHEN es_cerrada THEN greatest(
    fecha_programada,
    CAST(from_utc_timestamp(ultimo_hito_en, 'America/Lima') AS DATE),
    CASE WHEN es_cancelada THEN CAST(from_utc_timestamp(cita_actualizada_en, 'America/Lima') AS DATE) END,
    CASE WHEN NOT es_cancelada AND ultimo_hito_en IS NULL THEN primer_cobro END
  ) END AS fecha_cierre
FROM resultados;

-- Feature table de asistencia: el historial de citas de cada paciente, válido desde fecha_corte.
-- La llave TIMESERIES permite una búsqueda point-in-time: para una fecha se toma la fila más reciente con
-- fecha_corte <= esa fecha. Por eso cada cita entra al historial el día siguiente a su cierre, y una cita del
-- día D solo ve citas cerradas hasta D - 1. Suma las citas cerradas de asistencia_citas.
-- Consulta de entrenamiento: consultas/features_asistencia_a_fecha.sql
CREATE OR REFRESH MATERIALIZED VIEW gold.agendamiento_medico.features_asistencia_paciente (
  afiliacion_id         INT    NOT NULL COMMENT 'Paciente: afiliación de SGH',
  fecha_corte           DATE   NOT NULL COMMENT 'Primer día en que valen estas features: el día siguiente al cierre de las citas que suma',
  citas_previas         BIGINT NOT NULL COMMENT 'Citas no canceladas cerradas antes de fecha_corte',
  asistencias_previas   BIGINT NOT NULL COMMENT 'Citas previas en las que el paciente vino: triaje, refracción, consulta o cobro sin anular',
  atenciones_previas    BIGINT NOT NULL COMMENT 'Citas previas con la consulta completada',
  ausencias_previas     BIGINT NOT NULL COMMENT 'Citas previas sin cancelar, sin hito ni cobro',
  cancelaciones_previas BIGINT NOT NULL COMMENT 'Citas canceladas cerradas antes de fecha_corte',
  tasa_ausencia_previa  DOUBLE          COMMENT 'ausencias_previas / citas_previas; vacía si no hay citas previas',
  fecha_ultima_cita     DATE            COMMENT 'Fecha programada de la última cita previa no cancelada',
  fecha_ultima_atencion DATE            COMMENT 'Fecha programada de la última cita previa con consulta completada',
  fecha_ultima_ausencia DATE            COMMENT 'Fecha programada de la última ausencia previa',
  CONSTRAINT features_asistencia_paciente_pk PRIMARY KEY (afiliacion_id, fecha_corte TIMESERIES)
)
COMMENT 'Feature table: historial de asistencia por paciente y fecha_corte, para anticipar ausencias sin datos del futuro'
AS
WITH por_dia AS (
  SELECT
    afiliacion_id,
    date_add(fecha_cierre, 1) AS fecha_corte,
    COUNT_IF(NOT es_cancelada) AS citas,
    COUNT_IF(es_asistencia) AS asistencias,
    COUNT_IF(es_atencion) AS atenciones,
    COUNT_IF(es_ausencia) AS ausencias,
    COUNT_IF(es_cancelada) AS cancelaciones,
    MAX(fecha_programada) FILTER (WHERE NOT es_cancelada) AS ultima_cita,
    MAX(fecha_programada) FILTER (WHERE es_atencion) AS ultima_atencion,
    MAX(fecha_programada) FILTER (WHERE es_ausencia) AS ultima_ausencia
  FROM gold.agendamiento_medico.asistencia_citas
  WHERE es_cerrada
  GROUP BY afiliacion_id, date_add(fecha_cierre, 1)
)
SELECT
  afiliacion_id,
  fecha_corte,
  SUM(citas) OVER historial AS citas_previas,
  SUM(asistencias) OVER historial AS asistencias_previas,
  SUM(atenciones) OVER historial AS atenciones_previas,
  SUM(ausencias) OVER historial AS ausencias_previas,
  SUM(cancelaciones) OVER historial AS cancelaciones_previas,
  try_divide(SUM(ausencias) OVER historial, SUM(citas) OVER historial) AS tasa_ausencia_previa,
  MAX(ultima_cita) OVER historial AS fecha_ultima_cita,
  MAX(ultima_atencion) OVER historial AS fecha_ultima_atencion,
  MAX(ultima_ausencia) OVER historial AS fecha_ultima_ausencia
FROM por_dia
WINDOW historial AS (PARTITION BY afiliacion_id ORDER BY fecha_corte ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW);
