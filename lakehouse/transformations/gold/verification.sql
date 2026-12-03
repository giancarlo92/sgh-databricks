-- Verificación de solo lectura. La ejecuta el job SGH - Verificación gold cuando Silver y Gold están materializadas.
-- diferencias cuenta claves, filas, grupos o días según la prueba. AVISO identifica un faltante o una anomalía del origen.
SET TIME ZONE 'UTC';

CREATE OR REPLACE TEMPORARY VIEW verificacion AS
WITH granos AS (
  SELECT 'gold.configuracion.dim_fecha' AS tabla,
    COUNT(*) - COUNT(DISTINCT struct(fecha)) AS duplicadas,
    COUNT_IF(fecha IS NULL OR fecha_id IS NULL) AS claves_faltantes
  FROM gold.configuracion.dim_fecha
  UNION ALL
  SELECT 'gold.configuracion.dim_sede',
    COUNT(*) - COUNT(DISTINCT struct(sede_id)),
    COUNT_IF(sede_id IS NULL OR vigente_desde IS NULL)
  FROM gold.configuracion.dim_sede
  UNION ALL
  SELECT 'gold.configuracion.dim_consultorio',
    COUNT(*) - COUNT(DISTINCT struct(consultorio_id)),
    COUNT_IF(consultorio_id IS NULL OR vigente_desde IS NULL)
  FROM gold.configuracion.dim_consultorio
  UNION ALL
  SELECT 'gold.configuracion.dim_servicio',
    COUNT(*) - COUNT(DISTINCT struct(servicio_id)),
    COUNT_IF(servicio_id IS NULL)
  FROM gold.configuracion.dim_servicio
  UNION ALL
  SELECT 'gold.configuracion.arancel_vigente',
    COUNT(*) - COUNT(DISTINCT struct(arancel_id, vigente_desde, lote_desde)),
    COUNT_IF(arancel_id IS NULL OR vigente_desde IS NULL OR lote_desde IS NULL)
  FROM gold.configuracion.arancel_vigente
  UNION ALL
  SELECT 'gold.personal.dim_profesional',
    COUNT(*) - COUNT(DISTINCT struct(profesional_id)),
    COUNT_IF(profesional_id IS NULL OR vigente_desde IS NULL)
  FROM gold.personal.dim_profesional
  UNION ALL
  SELECT 'gold.personal.asignacion_especialidad',
    COUNT(*) - COUNT(DISTINCT struct(asignacion_id)),
    COUNT_IF(asignacion_id IS NULL OR profesional_id IS NULL OR especialidad_id IS NULL)
  FROM gold.personal.asignacion_especialidad
  UNION ALL
  SELECT 'gold.admision.fact_altas_afiliacion',
    COUNT(*) - COUNT(DISTINCT struct(afiliacion_id)),
    COUNT_IF(afiliacion_id IS NULL OR fecha_alta IS NULL)
  FROM gold.admision.fact_altas_afiliacion
  UNION ALL
  SELECT 'gold.admision.dim_paciente',
    COUNT(*) - COUNT(DISTINCT struct(afiliacion_id)),
    COUNT_IF(afiliacion_id IS NULL OR paciente IS NULL)
  FROM gold.admision.dim_paciente
  UNION ALL
  SELECT 'gold.admision.afiliaciones_corte',
    COUNT(*) - COUNT(DISTINCT struct(fecha_corte, pais_id, departamento_id, provincia_id, distrito_id)),
    COUNT_IF(fecha_corte IS NULL)
  FROM gold.admision.afiliaciones_corte
  UNION ALL
  SELECT 'gold.agendamiento_medico.fact_citas',
    COUNT(*) - COUNT(DISTINCT struct(cita_id)),
    COUNT_IF(cita_id IS NULL OR afiliacion_id IS NULL OR bloque_id IS NULL OR fecha_programada IS NULL)
  FROM gold.agendamiento_medico.fact_citas
  UNION ALL
  SELECT 'gold.agendamiento_medico.capacidad_medica',
    COUNT(*) - COUNT(DISTINCT struct(bloque_id, numero_cupo)),
    COUNT_IF(bloque_id IS NULL OR numero_cupo IS NULL OR fecha_programada IS NULL)
  FROM gold.agendamiento_medico.capacidad_medica
  UNION ALL
  SELECT 'gold.agendamiento_medico.asistencia_citas',
    COUNT(*) - COUNT(DISTINCT struct(cita_id)),
    COUNT_IF(cita_id IS NULL OR resultado IS NULL OR es_cerrada IS NULL)
  FROM gold.agendamiento_medico.asistencia_citas
  UNION ALL
  SELECT 'gold.agendamiento_medico.features_asistencia_paciente',
    COUNT(*) - COUNT(DISTINCT struct(afiliacion_id, fecha_corte)),
    COUNT_IF(afiliacion_id IS NULL OR fecha_corte IS NULL)
  FROM gold.agendamiento_medico.features_asistencia_paciente
  UNION ALL
  SELECT 'gold.economia.fact_movimientos_caja',
    COUNT(*) - COUNT(DISTINCT struct(movimiento_id)),
    COUNT_IF(movimiento_id IS NULL OR tipo_movimiento IS NULL
        OR CASE tipo_movimiento
             WHEN 'cobro_comprobante' THEN comprobante_id IS NULL
             WHEN 'anulacion' THEN comprobante_id IS NULL
             WHEN 'cobro_cuota' THEN cuota_id IS NULL
             WHEN 'egreso' THEN egreso_id IS NULL
             WHEN 'ingreso' THEN egreso_id IS NULL
             WHEN 'devolucion' THEN comprobante_id IS NULL
             ELSE true
           END)
  FROM gold.economia.fact_movimientos_caja
  UNION ALL
  SELECT 'gold.economia.cuotas_corte',
    COUNT(*) - COUNT(DISTINCT struct(cuota_id, fecha_corte)),
    COUNT_IF(cuota_id IS NULL OR fecha_corte IS NULL)
  FROM gold.economia.cuotas_corte
  UNION ALL
  SELECT 'gold.atenciones.flujo_atenciones',
    COUNT(*) - COUNT(DISTINCT struct(atencion_id)),
    COUNT_IF(atencion_id IS NULL)
  FROM gold.atenciones.flujo_atenciones
  UNION ALL
  SELECT 'gold.atenciones.fact_actividad_clinica',
    COUNT(*) - COUNT(DISTINCT struct(tipo_actividad, actividad_id)),
    COUNT_IF(tipo_actividad IS NULL OR actividad_id IS NULL OR encuentro_id IS NULL OR atencion_id IS NULL
        OR CASE tipo_actividad
             WHEN 'diagnostico' THEN codigo IS NULL
             WHEN 'procedimiento' THEN codigo IS NULL
             WHEN 'receta' THEN receta_id IS NULL OR producto_id IS NULL
             ELSE true
           END)
  FROM gold.atenciones.fact_actividad_clinica
  UNION ALL
  SELECT 'gold.centro_quirurgico.cirugias_programadas',
    COUNT(*) - COUNT(DISTINCT struct(programacion_id)),
    COUNT_IF(programacion_id IS NULL OR cita_id IS NULL)
  FROM gold.centro_quirurgico.cirugias_programadas
  UNION ALL
  SELECT 'gold.centro_quirurgico.cirugias_realizadas',
    COUNT(*) - COUNT(DISTINCT struct(parte_id)),
    COUNT_IF(parte_id IS NULL OR programacion_id IS NULL OR fecha_realizada IS NULL)
  FROM gold.centro_quirurgico.cirugias_realizadas
  UNION ALL
  SELECT 'gold.centro_quirurgico.suspensiones',
    COUNT(*) - COUNT(DISTINCT struct(suspension_id)),
    COUNT_IF(suspension_id IS NULL OR programacion_id IS NULL OR fecha_suspendida IS NULL)
  FROM gold.centro_quirurgico.suspensiones
  UNION ALL
  SELECT 'gold.farmacia.fact_venta_farmacia',
    COUNT(*) - COUNT(DISTINCT struct(venta_id)),
    COUNT_IF(venta_id IS NULL OR farmacia_id IS NULL OR movimiento_id IS NULL)
  FROM gold.farmacia.fact_venta_farmacia
  UNION ALL
  SELECT 'gold.farmacia.fact_venta_linea',
    COUNT(*) - COUNT(DISTINCT struct(linea_id)),
    COUNT_IF(linea_id IS NULL OR venta_id IS NULL OR producto_id IS NULL)
  FROM gold.farmacia.fact_venta_linea
  UNION ALL
  SELECT 'gold.farmacia.fact_kardex',
    COUNT(*) - COUNT(DISTINCT struct(linea_id, almacen_id)),
    COUNT_IF(linea_id IS NULL OR almacen_id IS NULL OR movimiento_id IS NULL OR producto_id IS NULL)
  FROM gold.farmacia.fact_kardex
  UNION ALL
  SELECT 'gold.farmacia.stock_corte',
    COUNT(*) - COUNT(DISTINCT struct(fecha_corte, lote_corte, grano, almacen_id, producto_id, lote, fecha_vencimiento)),
    COUNT_IF(fecha_corte IS NULL OR lote_corte IS NULL OR grano IS NULL OR almacen_id IS NULL OR producto_id IS NULL
        OR (grano = 'lote' AND (lote IS NULL OR fecha_vencimiento IS NULL)))
  FROM gold.farmacia.stock_corte
  UNION ALL
  SELECT 'gold.farmacia.contratos_montura',
    COUNT(*) - COUNT(DISTINCT struct(contrato_id)),
    COUNT_IF(contrato_id IS NULL OR sede_id IS NULL OR fecha_emision IS NULL)
  FROM gold.farmacia.contratos_montura
  UNION ALL
  SELECT 'gold.eventos.recorrido_citas',
    COUNT(*) - COUNT(DISTINCT struct(correlacion_id)),
    COUNT_IF(correlacion_id IS NULL OR cita_id IS NULL)
  FROM gold.eventos.recorrido_citas
), versiones_arancel AS (
  SELECT *,
    named_struct('snapshot_at', vigente_desde, 'ingest_run_id', lote_desde) AS version_desde,
    CASE WHEN vigente_hasta IS NOT NULL
      THEN named_struct('snapshot_at', vigente_hasta, 'ingest_run_id', lote_hasta)
    END AS version_hasta
  FROM gold.configuracion.arancel_vigente
), cohortes_citas AS (
  SELECT fecha_programada, sede_id,
    COUNT_IF(es_citada) AS citadas,
    COUNT_IF(es_atendida) AS atendidas,
    COUNT_IF(es_cancelada) AS canceladas,
    COUNT_IF(es_ausente) AS ausentes
  FROM gold.agendamiento_medico.fact_citas
  GROUP BY fecha_programada, sede_id
), encuentros_completados AS (
  SELECT a.appointment_id AS cita_id, COUNT(DISTINCT a.id) AS atenciones_completadas
  FROM silver.atenciones.clinical_attention AS a
  JOIN silver.atenciones.clinical_encounter AS e ON e.clinical_attention_id = a.id
  WHERE a.is_active AND a.appointment_id IS NOT NULL AND e.is_active AND e.encounter_status_id = 3
  GROUP BY a.appointment_id
), cupos_por_bloque AS (
  SELECT bloque_id, COUNT(*) AS cupos,
    MIN(numero_cupos_bloque) AS cupos_declarados_min,
    MAX(numero_cupos_bloque) AS cupos_declarados_max,
    COUNT_IF(es_ocupado) AS ocupados,
    COUNT_IF(es_sobreocupado) AS sobreocupados
  FROM gold.agendamiento_medico.capacidad_medica
  GROUP BY bloque_id
), partes_activos AS (
  SELECT surgery_schedule_id AS programacion_id, COUNT(*) AS partes
  FROM silver.centro_quirurgico.surgery_record
  WHERE is_active
  GROUP BY surgery_schedule_id
), cohortes_cirugias AS (
  SELECT p.fecha_programada, p.sede_id, COUNT(*) AS programadas,
    COUNT_IF(p.tiene_parte_realizado) AS realizadas_gold,
    COUNT_IF(s.partes > 0) AS realizadas_silver
  FROM gold.centro_quirurgico.cirugias_programadas AS p
  LEFT JOIN partes_activos AS s USING (programacion_id)
  WHERE p.activo AND p.fecha_programada IS NOT NULL
  GROUP BY p.fecha_programada, p.sede_id
), pagos_silver AS (
  SELECT payment_voucher_id, SUM(amount) AS importe_total, SUM(amount) FILTER (WHERE is_active) AS importe_activo
  FROM silver.economia.payment_voucher_payment
  WHERE installment_id IS NULL
  GROUP BY payment_voucher_id
), arqueo_silver AS (
  SELECT concat(CASE WHEN v.voucher_status_type_id = 3 THEN 'anulacion:' ELSE 'cobro_comprobante:' END, v.id) AS movimiento_id,
    v.cash_register_id AS caja_id, v.created_by AS cajero_id,
    CASE WHEN v.voucher_status_type_id = 3 THEN 0 ELSE COALESCE(p.importe_activo, 0) END AS importe_cobrado,
    CASE WHEN v.voucher_status_type_id = 3 THEN COALESCE(p.importe_total, 0) ELSE 0 END AS importe_anulado,
    0 AS importe_egreso
  FROM silver.economia.payment_voucher AS v
  LEFT JOIN pagos_silver AS p ON p.payment_voucher_id = v.id
  WHERE v.issue_date IS NOT NULL
  UNION ALL
  SELECT concat('cobro_cuota:', id), cash_register_id, updated_by, COALESCE(installment_amount, 0), 0, 0
  FROM silver.economia.payment_plan_installments
  WHERE payment_date IS NOT NULL
  UNION ALL
  SELECT concat('egreso:', id), cash_register_id, created_by, 0, 0, total
  FROM silver.economia.cash_in_out
  WHERE is_active AND in_out_type_id = 2
  UNION ALL
  -- Ingresos de caja y notas de crédito no cambian cobros, anulaciones ni egresos.
  SELECT concat('ingreso:', id), cash_register_id, created_by, 0, 0, 0
  FROM silver.economia.cash_in_out
  WHERE is_active AND in_out_type_id = 1
  UNION ALL
  SELECT concat('devolucion:', id), cash_register_id, created_by, 0, 0, 0
  FROM silver.economia.credit_note
  WHERE is_active
), arqueo_origen AS (
  SELECT m.*, c.branch_id AS sede_reporte_id
  FROM arqueo_silver AS m
  LEFT JOIN silver.economia.cash_register AS c ON c.id = m.caja_id AND c.__END_AT IS NULL
), arqueo_gold AS (
  SELECT movimiento_id, caja_id, cajero_id, sede_reporte_id, importe_cobrado, importe_anulado, importe_egreso
  FROM gold.economia.fact_movimientos_caja
  WHERE es_movimiento_arqueo
), stock_silver AS (
  SELECT s.fecha_corte, s.lote_corte, s.grano, s.pharmacy_warehouse_id AS almacen_id,
    s.product_id AS producto_id, s.lot AS lote, s.expiration_date AS fecha_vencimiento,
    SUM(s.quantity) AS unidades
  FROM silver.farmacia.stock_por_corte AS s
  JOIN silver.farmacia.cortes_stock AS c
    ON c.fecha_corte = s.fecha_corte AND c.lote_corte = s.lote_corte
  WHERE c.es_corte_completo
  GROUP BY s.fecha_corte, s.lote_corte, s.grano, s.pharmacy_warehouse_id, s.product_id, s.lot, s.expiration_date
), eventos_silver AS (
  SELECT correlation_id AS correlacion_id, COUNT(*) AS eventos
  FROM (
    SELECT correlation_id FROM silver.eventos.eventos_cita WHERE es_simulado IS TRUE AND correlation_id IS NOT NULL
    UNION ALL
    SELECT correlation_id FROM silver.eventos.eventos_atencion WHERE es_simulado IS TRUE AND correlation_id IS NOT NULL
  )
  GROUP BY correlation_id
), citas_cerradas_features AS (
  -- Recálculo independiente de la feature table: resultado y fecha de cierre de cada cita cerrada (sql/features.sql).
  SELECT c.cita_id, c.afiliacion_id, c.fecha_programada, c.es_cancelada,
    NOT c.es_cancelada AND (h.ultimo_hito_en IS NOT NULL OR p.cita_id IS NOT NULL) AS es_asistencia,
    NOT c.es_cancelada AND c.es_atendida AS es_atencion,
    NOT c.es_cancelada AND h.ultimo_hito_en IS NULL AND p.cita_id IS NULL AS es_ausencia,
    greatest(c.fecha_programada, CAST(from_utc_timestamp(h.ultimo_hito_en, 'America/Lima') AS DATE),
      CASE WHEN c.es_cancelada THEN CAST(from_utc_timestamp(c.cita_actualizada_en, 'America/Lima') AS DATE) END,
      CASE WHEN NOT c.es_cancelada AND h.ultimo_hito_en IS NULL THEN p.primer_cobro END)
      AS fecha_cierre
  FROM gold.agendamiento_medico.fact_citas AS c
  LEFT JOIN (
    SELECT cita_id, MAX(greatest(triaje_registrado_en, refraccion_registrada_en, atencion_registrada_en)) AS ultimo_hito_en
    FROM gold.atenciones.flujo_atenciones
    WHERE es_atencion_activa AND cita_id IS NOT NULL
    GROUP BY cita_id
  ) AS h ON h.cita_id = c.cita_id
  LEFT JOIN (
    SELECT a.cita_id, MIN(m.fecha_operativa) AS primer_cobro
    FROM gold.atenciones.flujo_atenciones AS a
    INNER JOIN gold.economia.fact_movimientos_caja AS m ON m.cuenta_id = a.cuenta_id
    WHERE a.es_atencion_activa AND m.tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota') AND m.importe_cobrado > 0
      AND NOT EXISTS (SELECT 1 FROM gold.economia.fact_movimientos_caja AS n
                      WHERE n.tipo_movimiento = 'anulacion' AND n.comprobante_id = m.comprobante_id)
    GROUP BY a.cita_id
  ) AS p ON p.cita_id = c.cita_id
  WHERE c.fecha_programada < (
    SELECT CAST(from_utc_timestamp(MAX(cita_creada_en), 'America/Lima') AS DATE) FROM gold.agendamiento_medico.fact_citas)
), features_esperadas AS (
  -- Por cita no cancelada, las features con solo las citas del paciente cerradas antes de su día, sin la feature table.
  SELECT c.cita_id,
    COUNT_IF(NOT p.es_cancelada) AS citas_previas,
    COUNT_IF(p.es_asistencia) AS asistencias_previas,
    COUNT_IF(p.es_atencion) AS atenciones_previas,
    COUNT_IF(p.es_ausencia) AS ausencias_previas,
    COUNT_IF(p.es_cancelada) AS cancelaciones_previas,
    MAX(p.fecha_programada) FILTER (WHERE NOT p.es_cancelada) AS fecha_ultima_cita,
    MAX(p.fecha_programada) FILTER (WHERE p.es_atencion) AS fecha_ultima_atencion,
    MAX(p.fecha_programada) FILTER (WHERE p.es_ausencia) AS fecha_ultima_ausencia
  FROM citas_cerradas_features AS c
  LEFT JOIN citas_cerradas_features AS p
    ON p.afiliacion_id = c.afiliacion_id AND p.fecha_cierre < c.fecha_programada
  WHERE NOT c.es_cancelada
  GROUP BY c.cita_id
), features_a_fecha AS (
  -- Las mismas citas con la búsqueda point-in-time de consultas/features_asistencia_a_fecha.sql.
  SELECT c.cita_id, f.citas_previas, f.asistencias_previas, f.atenciones_previas, f.ausencias_previas,
    f.cancelaciones_previas, f.tasa_ausencia_previa, f.fecha_ultima_cita, f.fecha_ultima_atencion, f.fecha_ultima_ausencia
  FROM citas_cerradas_features AS c
  LEFT JOIN gold.agendamiento_medico.features_asistencia_paciente AS f
    ON f.afiliacion_id = c.afiliacion_id AND f.fecha_corte <= c.fecha_programada
  WHERE NOT c.es_cancelada
  QUALIFY ROW_NUMBER() OVER (PARTITION BY c.cita_id ORDER BY f.fecha_corte DESC NULLS LAST) = 1
), pruebas AS (
  SELECT concat(tabla, ' | ', control) AS prueba, diferencias, false AS aviso
  FROM granos
  LATERAL VIEW STACK(2,
    'filas repetidas en el grano', duplicadas,
    'claves requeridas ausentes', claves_faltantes
  ) expansion AS control, diferencias

  UNION ALL
  SELECT 'Calendario | días faltantes y límites UTC del día de Lima',
    GREATEST(COALESCE(datediff(MAX(fecha), MIN(fecha)) + 1, 1) - COUNT(DISTINCT fecha), 0)
      + COUNT_IF(NOT (fecha_id <=> CAST(date_format(fecha, 'yyyyMMdd') AS INT))
        OR NOT (inicio_dia_utc <=> to_utc_timestamp(CAST(fecha AS TIMESTAMP), 'America/Lima'))
        OR NOT (inicio_dia_siguiente_utc <=> to_utc_timestamp(CAST(date_add(fecha, 1) AS TIMESTAMP), 'America/Lima'))),
    false
  FROM gold.configuracion.dim_fecha
  UNION ALL
  SELECT 'Arancel | inicio y fin de vigencia observada', COUNT_IF(
    (vigente_hasta IS NULL) <> (lote_hasta IS NULL) OR version_hasta <= version_desde
  ), false
  FROM versiones_arancel
  UNION ALL
  SELECT 'Arancel | solapamientos de versiones activas para el mismo servicio y plan', COUNT(*), false
  FROM versiones_arancel AS a
  JOIN versiones_arancel AS b ON a.servicio_id = b.servicio_id AND a.plan_id = b.plan_id
    AND struct(a.version_desde, a.arancel_id) < struct(b.version_desde, b.arancel_id)
    AND (a.version_hasta IS NULL OR b.version_desde < a.version_hasta)
    AND (b.version_hasta IS NULL OR a.version_desde < b.version_hasta)
  WHERE COALESCE(a.activo, true) AND COALESCE(b.activo, true)
  UNION ALL
  SELECT 'Atenciones | arancel asignado fuera de su servicio, plan o fecha de referencia', COUNT(*), false
  FROM gold.atenciones.flujo_atenciones AS f
  LEFT ANTI JOIN gold.configuracion.arancel_vigente AS a
    ON a.arancel_id = f.arancel_id AND a.servicio_id = f.servicio_id AND a.plan_id = f.plan_id
    AND a.vigente_desde = f.arancel_vigente_desde AND a.vigente_hasta <=> f.arancel_vigente_hasta
    AND a.importe_arancel <=> f.importe_arancel_planificado
    AND f.referencia_arancel_en >= a.vigente_desde
    AND (a.vigente_hasta IS NULL OR f.referencia_arancel_en < a.vigente_hasta)
    AND COALESCE(a.activo, true)
  WHERE f.arancel_id IS NOT NULL
  UNION ALL
  SELECT 'Atenciones | arancel observable sin asignación', COUNT(*), false
  FROM gold.atenciones.flujo_atenciones AS f
  LEFT SEMI JOIN gold.configuracion.arancel_vigente AS a
    ON a.servicio_id = f.servicio_id AND a.plan_id = f.plan_id
    AND f.referencia_arancel_en >= a.vigente_desde
    AND (a.vigente_hasta IS NULL OR f.referencia_arancel_en < a.vigente_hasta)
    AND COALESCE(a.activo, true)
  WHERE f.arancel_id IS NULL
  UNION ALL
  SELECT 'Atenciones | servicio y plan informados sin arancel vigente observado',
    COUNT_IF(servicio_id IS NOT NULL AND plan_id IS NOT NULL AND arancel_id IS NULL), true
  FROM gold.atenciones.flujo_atenciones

  UNION ALL
  SELECT 'Admisión | afiliaciones únicas en el historial Silver',
    ABS(COUNT(*) - (SELECT COUNT(DISTINCT id) FROM silver.admision.affiliations)), false
  FROM gold.admision.fact_altas_afiliacion
  UNION ALL
  SELECT 'Admisión | fecha de alta registrada en el día de Lima', COUNT(*), false
  FROM gold.admision.fact_altas_afiliacion AS g
  LEFT ANTI JOIN silver.admision.affiliations AS s
    ON s.id = g.afiliacion_id AND s.__START_AT.snapshot_at = g.observado_desde
    AND g.fecha_alta = CAST(from_utc_timestamp(s.affiliation_date, 'America/Lima') AS DATE)
  UNION ALL
  SELECT 'Admisión | componentes del total de afiliaciones vigentes',
    COUNT_IF(registros_vigentes < 0 OR afiliaciones_activas < 0 OR afiliaciones_inactivas < 0 OR registros_desactivados < 0
      OR afiliaciones_activas + afiliaciones_inactivas + registros_desactivados <> registros_vigentes), false
  FROM gold.admision.afiliaciones_corte
  UNION ALL
  SELECT 'Citas | filas de Silver y Gold',
    ABS(COUNT(*) - (SELECT COUNT(*) FROM silver.agendamiento_medico.appointments)), false
  FROM gold.agendamiento_medico.fact_citas
  UNION ALL
  SELECT 'Citas | atenciones completadas por cita según encuentros activos de Silver',
    COUNT_IF(NOT (c.atenciones_completadas <=> COALESCE(e.atenciones_completadas, 0))
      OR NOT (c.es_atendida <=> (COALESCE(e.atenciones_completadas, 0) > 0))
      OR c.atenciones_completadas > c.atenciones_activas), false
  FROM gold.agendamiento_medico.fact_citas AS c
  LEFT JOIN encuentros_completados AS e USING (cita_id)
  UNION ALL
  SELECT 'Citas | numeradores de atención, cancelación y ausencia dentro de su cohorte',
    COUNT_IF(atendidas > citadas OR canceladas > citadas OR ausentes > citadas), false
  FROM cohortes_citas
  UNION ALL
  SELECT 'Citas | bloque de agenda sin vigencia observada para la cita',
    COUNT_IF(NOT es_bloque_vigente_observado), true
  FROM gold.agendamiento_medico.fact_citas
  UNION ALL
  SELECT 'Asistencia | resultado y fecha de cierre de cada cita igual al recálculo', COUNT(*), false
  FROM gold.agendamiento_medico.fact_citas AS c
  FULL OUTER JOIN gold.agendamiento_medico.asistencia_citas AS a ON a.cita_id = c.cita_id
  LEFT JOIN citas_cerradas_features AS e ON e.cita_id = c.cita_id
  WHERE c.cita_id IS NULL OR a.cita_id IS NULL
    OR NOT (a.es_cerrada <=> (e.cita_id IS NOT NULL))
    OR NOT (a.es_cancelada <=> c.es_cancelada)
    OR NOT (a.es_asistencia <=> COALESCE(e.es_asistencia, false))
    OR NOT (a.es_atencion <=> COALESCE(e.es_atencion, false))
    OR NOT (a.es_ausencia <=> COALESCE(e.es_ausencia, false))
    OR NOT (a.fecha_cierre <=> e.fecha_cierre)
    OR NOT (a.resultado <=> CASE WHEN c.es_cancelada THEN 'cancelada' WHEN e.cita_id IS NULL THEN 'pendiente'
                                 WHEN e.es_ausencia THEN 'ausencia' WHEN e.es_atencion THEN 'atencion'
                                 ELSE 'asistencia' END)
  UNION ALL
  SELECT 'Features | búsqueda point-in-time igual al recálculo con solo citas anteriores', COUNT(*), false
  FROM features_esperadas AS e
  FULL OUTER JOIN features_a_fecha AS a ON a.cita_id = e.cita_id
  WHERE e.cita_id IS NULL OR a.cita_id IS NULL
    OR e.citas_previas <> COALESCE(a.citas_previas, 0)
    OR e.asistencias_previas <> COALESCE(a.asistencias_previas, 0)
    OR e.atenciones_previas <> COALESCE(a.atenciones_previas, 0)
    OR e.ausencias_previas <> COALESCE(a.ausencias_previas, 0)
    OR e.cancelaciones_previas <> COALESCE(a.cancelaciones_previas, 0)
    OR NOT (try_divide(e.ausencias_previas, e.citas_previas) <=> a.tasa_ausencia_previa)
    OR NOT (e.fecha_ultima_cita <=> a.fecha_ultima_cita)
    OR NOT (e.fecha_ultima_atencion <=> a.fecha_ultima_atencion)
    OR NOT (e.fecha_ultima_ausencia <=> a.fecha_ultima_ausencia)
  UNION ALL
  SELECT 'Features | componentes del historial y fechas anteriores al corte',
    COUNT_IF(asistencias_previas + ausencias_previas <> citas_previas OR atenciones_previas > asistencias_previas
      OR citas_previas + cancelaciones_previas = 0
      OR NOT (tasa_ausencia_previa <=> try_divide(ausencias_previas, citas_previas))
      OR fecha_ultima_cita >= fecha_corte OR fecha_ultima_atencion >= fecha_corte OR fecha_ultima_ausencia >= fecha_corte),
    false
  FROM gold.agendamiento_medico.features_asistencia_paciente
  UNION ALL
  SELECT 'Capacidad | secuencia, duración y ocupación de los cupos',
    COUNT_IF(numero_cupo < 1 OR numero_cupo > numero_cupos_bloque
      OR inicio_cupo IS NULL OR fin_cupo IS NULL OR inicio_cupo < inicio_bloque OR fin_cupo > fin_bloque
      OR timestampdiff(MICROSECOND, inicio_cupo, fin_cupo) <> CAST(duracion_cupo_minutos AS BIGINT) * 60000000
      OR citas_ocupantes < 0 OR NOT (es_ocupado <=> (citas_ocupantes > 0))
      OR NOT (es_sobreocupado <=> (citas_ocupantes > 1))), false
  FROM gold.agendamiento_medico.capacidad_medica
  UNION ALL
  SELECT 'Capacidad | cantidad de cupos por bloque y numeradores de ocupación',
    COUNT_IF(cupos <> cupos_declarados_min OR cupos <> cupos_declarados_max
      OR ocupados > cupos OR sobreocupados > ocupados), false
  FROM cupos_por_bloque
  UNION ALL
  SELECT 'Capacidad | cupos con más de una cita ocupante', COUNT_IF(es_sobreocupado), true
  FROM gold.agendamiento_medico.capacidad_medica
  UNION ALL
  SELECT 'Atenciones | filas de la bandeja frente a Silver',
    ABS(COUNT(*) - (SELECT COUNT(*) FROM silver.atenciones.clinical_attention)), false
  FROM gold.atenciones.flujo_atenciones
  UNION ALL
  SELECT 'Atenciones | duraciones de hitos negativas',
    COUNT_IF(minutos_triaje_a_refraccion < 0 OR minutos_triaje_a_registro_atencion < 0
      OR minutos_refraccion_a_registro_atencion < 0), false
  FROM gold.atenciones.flujo_atenciones
  UNION ALL
  SELECT 'Actividad clínica | cantidades recetadas negativas', COUNT_IF(cantidad_recetada < 0), false
  FROM gold.atenciones.fact_actividad_clinica

  UNION ALL
  SELECT 'Cirugía | partes Gold frente a Silver',
    ABS(COUNT(*) - (SELECT COUNT(*) FROM silver.centro_quirurgico.surgery_record)), false
  FROM gold.centro_quirurgico.cirugias_realizadas
  UNION ALL
  SELECT 'Cirugía | numerador por programación con parte activo y misma cohorte',
    COUNT_IF(realizadas_gold > programadas OR realizadas_gold <> realizadas_silver), false
  FROM cohortes_cirugias
  UNION ALL
  SELECT 'Cirugía | duración negativa o incoherente con el estado de sus horas',
    COUNT_IF(duracion_minutos < 0 OR NOT ((duracion_minutos IS NOT NULL) <=> (estado_duracion = 'valida'))), false
  FROM gold.centro_quirurgico.cirugias_realizadas
  UNION ALL
  SELECT 'Cirugía | parte activo sin duración registrada válida', COUNT_IF(activo AND estado_duracion <> 'valida'), true
  FROM gold.centro_quirurgico.cirugias_realizadas

  UNION ALL
  SELECT 'Caja | movimientos, sede, cajero e importes de Arqueo frente a Silver', COUNT(*), false
  FROM arqueo_origen AS s
  FULL OUTER JOIN arqueo_gold AS g ON g.movimiento_id = s.movimiento_id
  WHERE s.movimiento_id IS NULL OR g.movimiento_id IS NULL
    OR NOT (s.caja_id <=> g.caja_id) OR NOT (s.cajero_id <=> g.cajero_id)
    OR NOT (s.sede_reporte_id <=> g.sede_reporte_id)
    OR NOT (s.importe_cobrado <=> g.importe_cobrado)
    OR NOT (s.importe_anulado <=> g.importe_anulado)
    OR NOT (s.importe_egreso <=> g.importe_egreso)
  UNION ALL
  SELECT 'Caja | cobros, anulaciones y egresos con importe negativo',
    COUNT_IF(importe_cobrado < 0 OR importe_anulado < 0 OR importe_egreso < 0), false
  FROM gold.economia.fact_movimientos_caja
  UNION ALL
  SELECT 'Caja | fecha operativa, de farmacia o de anulación fuera del día en Lima',
    COUNT_IF(NOT (fecha_operativa <=> CAST(from_utc_timestamp(operacion_en, 'America/Lima') AS DATE))
      OR NOT (fecha_cobro_farmacia <=> CAST(from_utc_timestamp(cobro_farmacia_en, 'America/Lima') AS DATE))
      OR NOT (fecha_anulacion <=> CAST(from_utc_timestamp(anulado_en, 'America/Lima') AS DATE))), false
  FROM gold.economia.fact_movimientos_caja
  UNION ALL
  SELECT 'Caja | movimientos de Arqueo sin cajero, sede vigente o fecha operativa',
    COUNT_IF(es_movimiento_arqueo AND (cajero_id IS NULL OR sede_reporte_id IS NULL OR fecha_operativa IS NULL)), true
  FROM gold.economia.fact_movimientos_caja
  UNION ALL
  SELECT 'Caja | comprobantes emitidos o cuotas cobradas sin referencia de documento',
    COUNT_IF(es_movimiento_arqueo AND tipo_movimiento NOT IN ('egreso', 'ingreso') AND referencia_documento IS NULL), true
  FROM gold.economia.fact_movimientos_caja
  UNION ALL
  SELECT 'Caja | cuotas cobradas cuyo desglose activo difiere del importe nominal', COUNT(*), true
  FROM silver.economia.payment_plan_installments AS c
  JOIN (
    SELECT payment_voucher_id, installment_id, SUM(amount) AS importe
    FROM silver.economia.payment_voucher_payment
    WHERE is_active AND installment_id IS NOT NULL
    GROUP BY payment_voucher_id, installment_id
  ) AS p ON p.payment_voucher_id = c.payment_voucher_id AND p.installment_id = c.id
  WHERE (c.payment_date IS NOT NULL OR (c.is_active AND c.payment_status_type_id = 2))
    AND NOT (c.installment_amount <=> ROUND(p.importe, 2))
  UNION ALL
  SELECT 'Caja | anomalías de integridad registradas por Silver', COUNT(*), true
  FROM silver.economia.alertas_conciliacion
  UNION ALL
  SELECT 'Cuotas | fechas fuera de vigencia observada o clasificación de vencimiento incoherente',
    COUNT_IF(fecha_corte < fecha_creacion
      OR fecha_corte > CAST(from_utc_timestamp(economia_observada_en, 'America/Lima') AS DATE)
      OR (estado_corte = 'vencida' AND (fecha_vencimiento IS NULL OR fecha_vencimiento >= fecha_corte))
      OR (estado_corte = 'por_vencer' AND (fecha_vencimiento IS NULL OR fecha_vencimiento < fecha_corte))), false
  FROM gold.economia.cuotas_corte
  UNION ALL
  SELECT 'Cuotas | saldos negativos o componentes por encima del pendiente',
    COUNT_IF(saldo_pendiente < 0 OR saldo_por_vencer < 0 OR saldo_vencido < 0
      OR saldo_vencido + saldo_por_vencer > saldo_pendiente), false
  FROM gold.economia.cuotas_corte
  UNION ALL
  SELECT 'Cuotas | saldo al corte insuficientemente documentado', COUNT_IF(saldo_pendiente IS NULL), true
  FROM gold.economia.cuotas_corte

  UNION ALL
  SELECT 'Kardex | filas de detalles con movimiento activo y almacén afectado en Silver',
    ABS(COUNT(*) - (
      SELECT COUNT(*)
      FROM silver.farmacia.pharmacy_warehouse_movement AS m
      JOIN silver.farmacia.pharmacy_warehouse_movement_detail AS d ON d.movement_id = m.id
      WHERE m.is_active AND ((m.movement_type = 'E' AND m.destination_id IS NOT NULL)
        OR (m.movement_type = 'S' AND m.origin_id IS NOT NULL))
    )), false
  FROM gold.farmacia.fact_kardex
  UNION ALL
  SELECT 'Kardex | signo y componentes del movimiento de unidades',
    COUNT_IF(entradas < 0 OR salidas < 0 OR NOT (delta_unidades <=> (entradas - salidas))
      OR (tipo_movimiento = 'E' AND salidas <> 0) OR (tipo_movimiento = 'S' AND entradas <> 0)), false
  FROM gold.farmacia.fact_kardex
  UNION ALL
  SELECT 'Inventario | existencias por corte completo, almacén, producto y grano frente a Silver', COUNT(*), false
  FROM stock_silver AS s
  FULL OUTER JOIN gold.farmacia.stock_corte AS g
    ON g.fecha_corte = s.fecha_corte AND g.lote_corte = s.lote_corte AND g.grano = s.grano
    AND g.almacen_id = s.almacen_id AND g.producto_id = s.producto_id
    AND g.lote <=> s.lote AND g.fecha_vencimiento <=> s.fecha_vencimiento
  WHERE s.lote_corte IS NULL OR g.lote_corte IS NULL OR NOT (s.unidades <=> g.unidades)
  UNION ALL
  SELECT 'Inventario | días restantes y riesgo según fecha de vencimiento y corte',
    COUNT_IF(grano = 'lote' AND (
      NOT (dias_restantes <=> CASE WHEN fecha_vencimiento IS NOT NULL THEN greatest(0, datediff(fecha_vencimiento, fecha_operativa)) END)
      OR NOT (nivel_riesgo <=> CASE WHEN dias_restantes < 90 THEN 'critical'
                                   WHEN dias_restantes < 180 THEN 'medium'
                                   WHEN dias_restantes >= 180 THEN 'preventive' END)
    )), false
  FROM gold.farmacia.stock_corte
  UNION ALL
  SELECT 'Inventario | existencias negativas registradas por el origen', COUNT_IF(unidades < 0), true
  FROM gold.farmacia.stock_corte
  UNION ALL
  SELECT 'Ventas de farmacia | unidades negativas en líneas de dispensación', COUNT_IF(unidades < 0), true
  FROM gold.farmacia.fact_venta_linea
  UNION ALL
  SELECT 'Contratos | saldo contractual según total, adelanto y descuento',
    COUNT_IF(NOT (saldo_contractual <=> (importe_total - importe_adelanto - importe_descuento))), false
  FROM gold.farmacia.contratos_montura
  UNION ALL
  SELECT 'Contratos | más de una preventa cobrada por contrato', COUNT_IF(varias_preventas_cobradas), true
  FROM gold.farmacia.contratos_montura

  UNION ALL
  SELECT 'Eventos | mismas citas y eventos que en Silver', COUNT(*), false
  FROM eventos_silver AS s
  FULL OUTER JOIN gold.eventos.recorrido_citas AS g ON g.correlacion_id = s.correlacion_id
  WHERE s.correlacion_id IS NULL OR g.correlacion_id IS NULL OR NOT (g.eventos <=> s.eventos) OR g.es_simulado IS NOT TRUE
  UNION ALL
  SELECT 'Eventos | hitos antes de la reserva', COUNT_IF(llegada_at < reserva_at OR triaje_at < reserva_at
    OR refraccion_at < reserva_at OR consulta_at < reserva_at OR cancelacion_at < reserva_at OR ausencia_at < reserva_at), false
  FROM gold.eventos.recorrido_citas
  UNION ALL
  SELECT 'Eventos | tiempos negativos entre hitos', COUNT_IF(minutos_llegada_a_triaje < 0
    OR minutos_llegada_a_consulta < 0 OR minutos_triaje_a_consulta < 0), false
  FROM gold.eventos.recorrido_citas
  UNION ALL
  SELECT 'Eventos | citas que no existen en SGH', COUNT_IF(NOT existe_en_sgh), false
  FROM gold.eventos.recorrido_citas
  UNION ALL
  SELECT 'Eventos | resultado distinto al de la regla de asistencia (asistencia_citas)', COUNT_IF(NOT coincide_con_sgh), true
  FROM gold.eventos.recorrido_citas
)
SELECT prueba, diferencias,
  CASE WHEN diferencias = 0 THEN 'OK' WHEN aviso THEN 'AVISO' ELSE 'ERROR' END AS estado
FROM pruebas;

-- Detalle de las pruebas que no dieron OK.
SELECT estado, prueba, diferencias FROM verificacion WHERE estado <> 'OK' ORDER BY estado, prueba;

-- La tarea falla si hay un ERROR o si cambió la cantidad de pruebas (103).
SELECT CASE
  WHEN count_if(estado = 'ERROR') > 0 OR count(*) <> 103
    THEN raise_error(concat('Verificación de Gold: ', count_if(estado = 'ERROR'), ' errores en ', count(*), ' pruebas'))
  ELSE concat(count(*), ' pruebas · ', count_if(estado = 'OK'), ' OK · ', count_if(estado = 'AVISO'), ' avisos')
END AS resultado
FROM verificacion;
