-- :desde y :hasta son fechas inclusivas. :sede_id y :especialidad_id admiten NULL.
-- El importe de una cuenta puede aparecer en varias atenciones de la misma cuenta.
WITH atenciones_periodo AS (
  SELECT
    flujo.atencion_id,
    cita.cita_id,
    flujo.afiliacion_id,
    flujo.cuenta_id,
    cita.profesional_cita_actual_id AS profesional_id,
    cita.fecha_programada,
    cita.hora_inicio,
    cita.inicio_programado,
    cita.sede_cita_actual_id AS sede_id,
    sede.nombre AS sede,
    cita.consultorio_cita_actual_id AS consultorio_id,
    consultorio.nombre AS consultorio,
    flujo.especialidad_id,
    flujo.especialidad,
    cita.estado_cita_id,
    cita.estado_cita,
    flujo.servicio_id,
    flujo.plan_id,
    flujo.importe_arancel_planificado,
    flujo.arancel_vigente_desde,
    flujo.arancel_vigente_hasta,
    flujo.importe_arancel_catalogo_actual
  FROM gold.atenciones.flujo_atenciones flujo
  INNER JOIN gold.agendamiento_medico.fact_citas cita ON cita.cita_id = flujo.cita_id
  INNER JOIN gold.personal.dim_profesional profesional
    ON profesional.profesional_asignado_id = cita.profesional_cita_actual_id
  INNER JOIN gold.configuracion.dim_consultorio consultorio
    ON consultorio.consultorio_id = cita.consultorio_cita_actual_id
  LEFT JOIN gold.configuracion.dim_sede sede ON sede.sede_id = cita.sede_cita_actual_id
  WHERE flujo.es_atencion_activa
    AND flujo.es_afiliacion_actual
    AND cita.es_cita_activa
    AND cita.estado_cita_codigo IS NOT NULL
    AND cita.fecha_programada BETWEEN CAST(:desde AS DATE) AND CAST(:hasta AS DATE)
    AND (:sede_id IS NULL OR cita.sede_cita_actual_id = CAST(:sede_id AS INT))
    AND (:especialidad_id IS NULL OR flujo.especialidad_id = CAST(:especialidad_id AS INT))
),
cuentas AS (
  SELECT DISTINCT cuenta_id
  FROM atenciones_periodo
  WHERE cuenta_id IS NOT NULL
),
comprobantes AS (
  SELECT caja.cuenta_id, caja.comprobante_id, caja.importe_cuenta_citas
  FROM gold.economia.fact_movimientos_caja caja
  INNER JOIN cuentas ON cuentas.cuenta_id = caja.cuenta_id
  WHERE caja.tipo_movimiento = 'cobro_comprobante' AND caja.es_comprobante_elegible_citas
),
importes AS (
  SELECT cuenta_id, SUM(importe_cuenta_citas) AS importe_cobrado_cuenta
  FROM comprobantes
  GROUP BY cuenta_id
),
servicios AS (
  SELECT
    comprobante.cuenta_id,
    concat_ws(', ', sort_array(collect_set(servicio.nombre))) AS servicios_comprobante
  FROM comprobantes comprobante
  INNER JOIN silver.economia.payment_voucher_detail detalle
    ON detalle.payment_voucher_id = comprobante.comprobante_id AND COALESCE(detalle.is_active, true)
  INNER JOIN gold.configuracion.dim_servicio servicio ON servicio.servicio_id = detalle.service_catalog_id
  GROUP BY comprobante.cuenta_id
)
SELECT
  atencion.*,
  servicio.nombre AS servicio_planificado,
  servicios.servicios_comprobante,
  COALESCE(servicios.servicios_comprobante, servicio.nombre) AS servicio,
  importes.importe_cobrado_cuenta,
  COALESCE(importes.importe_cobrado_cuenta, atencion.importe_arancel_catalogo_actual) AS importe_mostrado_sgh
FROM atenciones_periodo atencion
LEFT JOIN gold.configuracion.dim_servicio servicio ON servicio.servicio_id = atencion.servicio_id
LEFT JOIN importes ON importes.cuenta_id = atencion.cuenta_id
LEFT JOIN servicios ON servicios.cuenta_id = atencion.cuenta_id
ORDER BY atencion.profesional_id, atencion.fecha_programada, atencion.inicio_programado, atencion.atencion_id;
