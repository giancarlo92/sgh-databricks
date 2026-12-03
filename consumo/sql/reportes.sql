-- Consultas del dashboard reportes. Cada una empieza con '-- @dataset <nombre>: <título>'.

-- @dataset ds_arq_cuadre: Arqueo · cuadre de caja
-- Cuadre de caja: cobros + ingresos - egresos - devoluciones.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), mov AS (
  SELECT m.*, s.nombre AS sede, COALESCE(d.nombre, 'Sin cajero') AS cajero
  FROM gold.economia.fact_movimientos_caja m CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = m.sede_reporte_id
  LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id
  WHERE m.es_movimiento_arqueo AND m.fecha_operativa >= periodo.ini AND m.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede) AND (:cajero = 'Todos' OR COALESCE(d.nombre, 'Sin cajero') = :cajero)
), totales AS (
  SELECT COALESCE(SUM(importe_cobrado), 0) AS cobros, COALESCE(SUM(importe_ingreso), 0) AS ingresos,
         COALESCE(SUM(importe_egreso), 0) AS egresos, COALESCE(SUM(importe_devolucion), 0) AS devoluciones
  FROM mov
)
SELECT stack(5,
  1, 'Cobros de comprobantes', '(+)', cobros,
  2, 'Ingresos de caja', '(+)', ingresos,
  3, 'Egresos de caja', '(−)', egresos,
  4, 'Devoluciones (notas de crédito)', '(−)', devoluciones,
  5, 'Total general recaudado', '=', cobros + ingresos - egresos - devoluciones
) AS (orden, concepto, operacion, monto)
FROM totales

-- @dataset ds_arq_kpis: Arqueo · indicadores
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), mov AS (
  SELECT m.*, s.nombre AS sede, COALESCE(d.nombre, 'Sin cajero') AS cajero
  FROM gold.economia.fact_movimientos_caja m CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = m.sede_reporte_id
  LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id
  WHERE m.es_movimiento_arqueo AND m.fecha_operativa >= periodo.ini AND m.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede) AND (:cajero = 'Todos' OR COALESCE(d.nombre, 'Sin cajero') = :cajero)
)
SELECT COALESCE(SUM(importe_cobrado), 0) AS pagados,
       COALESCE(SUM(importe_ingreso), 0) AS ingresos,
       COALESCE(SUM(importe_anulado), 0) AS anulados,
       COALESCE(SUM(importe_egreso), 0) AS egresos,
       COALESCE(SUM(importe_devolucion), 0) AS devoluciones,
       COALESCE(SUM(importe_cobrado + importe_ingreso - importe_egreso - importe_devolucion), 0) AS total_general
FROM mov

-- @dataset ds_arq_medios: Arqueo · por tipo de pago
-- Nombre del medio de pago con los mismos identificadores que usa SGH.
-- Consolidado por tipo de pago de los cobros válidos.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), mov AS (
  SELECT m.*, s.nombre AS sede, COALESCE(d.nombre, 'Sin cajero') AS cajero
  FROM gold.economia.fact_movimientos_caja m CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = m.sede_reporte_id
  LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id
  WHERE m.es_movimiento_arqueo AND m.fecha_operativa >= periodo.ini AND m.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede) AND (:cajero = 'Todos' OR COALESCE(d.nombre, 'Sin cajero') = :cajero)
)
SELECT CASE medio.medio_pago_id WHEN 1 THEN 'Efectivo' WHEN 2 THEN 'Tarjeta' WHEN 3 THEN 'Transferencia' WHEN 4 THEN 'Yape/Plin' ELSE 'Sin tipo' END AS medio_pago, SUM(medio.importe) AS total
FROM mov LATERAL VIEW explode(medios_pago) desglose AS medio
WHERE tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota')
GROUP BY ALL

-- @dataset ds_arq_movimientos: Arqueo · movimientos
-- Comprobantes y cuotas cobrados y comprobantes anulados, como en el detalle del Arqueo de SGH.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), mov AS (
  SELECT m.*, s.nombre AS sede, COALESCE(d.nombre, 'Sin cajero') AS cajero
  FROM gold.economia.fact_movimientos_caja m CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = m.sede_reporte_id
  LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id
  WHERE m.es_movimiento_arqueo AND m.fecha_operativa >= periodo.ini AND m.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede) AND (:cajero = 'Todos' OR COALESCE(d.nombre, 'Sin cajero') = :cajero)
)
SELECT m.fecha_operativa AS fecha, date_format(from_utc_timestamp(m.operacion_en, 'America/Lima'), 'HH:mm') AS hora,
       COALESCE(m.tipo_comprobante, 'Sin tipo') AS tipo, m.referencia_documento AS documento,
       v.comprador AS paciente,
       array_join(transform(m.medios_pago, x -> CASE x.medio_pago_id WHEN 1 THEN 'Efectivo' WHEN 2 THEN 'Tarjeta' WHEN 3 THEN 'Transferencia' WHEN 4 THEN 'Yape/Plin' ELSE 'Sin tipo' END), ', ') AS tipo_pago,
       v.sub_total, v.total AS total_documento,
       CASE WHEN m.tipo_movimiento = 'anulacion' THEN m.importe_anulado ELSE m.importe_cobrado END AS total,
       CASE WHEN m.tipo_movimiento = 'anulacion' THEN 'Anulado' ELSE 'Pagado' END AS estado,
       m.cajero, m.sede, m.operacion_en
FROM mov m
LEFT JOIN gold.economia.dim_comprobante v ON v.comprobante_id = m.comprobante_id
WHERE m.tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota', 'anulacion')
ORDER BY m.operacion_en, m.movimiento_id

-- @dataset ds_arq_resumen: Arqueo · cuadro de resumen
-- Cuadro de resumen de SGH: pagados y anulados por tipo de comprobante, ingresos y egresos por
-- concepto y devoluciones por medio de pago.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), mov AS (
  SELECT m.*, s.nombre AS sede, COALESCE(d.nombre, 'Sin cajero') AS cajero
  FROM gold.economia.fact_movimientos_caja m CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = m.sede_reporte_id
  LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id
  WHERE m.es_movimiento_arqueo AND m.fecha_operativa >= periodo.ini AND m.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede) AND (:cajero = 'Todos' OR COALESCE(d.nombre, 'Sin cajero') = :cajero)
), conceptos AS (
  SELECT ingreso_egreso_id, COALESCE(concepto, 'Sin concepto') AS concepto, SUM(importe) AS total
  FROM gold.economia.conceptos_caja
  GROUP BY ALL
)
SELECT '1 · Pagados' AS seccion, COALESCE(tipo_comprobante, 'Sin tipo') AS detalle,
       COUNT(*) AS cantidad, SUM(importe_cobrado) AS total
FROM mov WHERE tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota') GROUP BY ALL
UNION ALL
SELECT '2 · Ingresos', COALESCE(c.concepto, 'Sin concepto'), COUNT(DISTINCT m.movimiento_id),
       SUM(COALESCE(c.total, m.importe_ingreso))
FROM mov m LEFT JOIN conceptos c ON c.ingreso_egreso_id = m.egreso_id
WHERE m.tipo_movimiento = 'ingreso' GROUP BY ALL
UNION ALL
SELECT '3 · Anuladas', COALESCE(tipo_comprobante, 'Sin tipo'), COUNT(*), SUM(importe_anulado)
FROM mov WHERE tipo_movimiento = 'anulacion' GROUP BY ALL
UNION ALL
SELECT '4 · Egresos', COALESCE(c.concepto, 'Sin concepto'), COUNT(DISTINCT m.movimiento_id),
       SUM(COALESCE(c.total, m.importe_egreso))
FROM mov m LEFT JOIN conceptos c ON c.ingreso_egreso_id = m.egreso_id
WHERE m.tipo_movimiento = 'egreso' GROUP BY ALL
UNION ALL
SELECT '5 · Devoluciones', CASE medio.medio_pago_id WHEN 1 THEN 'Efectivo' WHEN 2 THEN 'Tarjeta' WHEN 3 THEN 'Transferencia' WHEN 4 THEN 'Yape/Plin' ELSE 'Sin tipo' END, COUNT(*), SUM(medio.importe)
FROM mov LATERAL VIEW explode(medios_pago) desglose AS medio
WHERE tipo_movimiento = 'devolucion' GROUP BY ALL

-- @dataset ds_bal_cajeros: Balance · por cajero
-- Consolidado de todos los cajeros de la sede con las mismas reglas del Arqueo.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), mov AS (
  SELECT m.*, s.nombre AS sede, COALESCE(d.nombre, 'Sin cajero') AS cajero
  FROM gold.economia.fact_movimientos_caja m CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = m.sede_reporte_id
  LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id
  WHERE m.es_movimiento_arqueo AND m.fecha_operativa >= periodo.ini AND m.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT sede, cajero,
       SUM(importe_cobrado) AS cobrado, SUM(importe_ingreso) AS ingresos, SUM(importe_anulado) AS anulado,
       SUM(importe_egreso) AS egresos, SUM(importe_devolucion) AS devoluciones,
       SUM(importe_cobrado + importe_ingreso - importe_egreso - importe_devolucion) AS neto
FROM mov GROUP BY ALL ORDER BY sede, neto DESC

-- @dataset ds_bal_cuadre: Balance · cuadre de caja
-- Cuadre de caja: cobros + ingresos - egresos - devoluciones.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), mov AS (
  SELECT m.*, s.nombre AS sede, COALESCE(d.nombre, 'Sin cajero') AS cajero
  FROM gold.economia.fact_movimientos_caja m CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = m.sede_reporte_id
  LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id
  WHERE m.es_movimiento_arqueo AND m.fecha_operativa >= periodo.ini AND m.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
), totales AS (
  SELECT COALESCE(SUM(importe_cobrado), 0) AS cobros, COALESCE(SUM(importe_ingreso), 0) AS ingresos,
         COALESCE(SUM(importe_egreso), 0) AS egresos, COALESCE(SUM(importe_devolucion), 0) AS devoluciones
  FROM mov
)
SELECT stack(5,
  1, 'Cobros de comprobantes', '(+)', cobros,
  2, 'Ingresos de caja', '(+)', ingresos,
  3, 'Egresos de caja', '(−)', egresos,
  4, 'Devoluciones (notas de crédito)', '(−)', devoluciones,
  5, 'Total general recaudado', '=', cobros + ingresos - egresos - devoluciones
) AS (orden, concepto, operacion, monto)
FROM totales

-- @dataset ds_bal_kpis: Balance · indicadores
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), mov AS (
  SELECT m.*, s.nombre AS sede, COALESCE(d.nombre, 'Sin cajero') AS cajero
  FROM gold.economia.fact_movimientos_caja m CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = m.sede_reporte_id
  LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id
  WHERE m.es_movimiento_arqueo AND m.fecha_operativa >= periodo.ini AND m.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT COALESCE(SUM(importe_cobrado), 0) AS pagados,
       COALESCE(SUM(importe_ingreso), 0) AS ingresos,
       COALESCE(SUM(importe_anulado), 0) AS anulados,
       COALESCE(SUM(importe_egreso), 0) AS egresos,
       COALESCE(SUM(importe_devolucion), 0) AS devoluciones,
       COALESCE(SUM(importe_cobrado + importe_ingreso - importe_egreso - importe_devolucion), 0) AS total_general
FROM mov

-- @dataset ds_bal_medios: Balance · por tipo de pago
-- Consolidado por tipo de pago de los cobros válidos.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), mov AS (
  SELECT m.*, s.nombre AS sede, COALESCE(d.nombre, 'Sin cajero') AS cajero
  FROM gold.economia.fact_movimientos_caja m CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = m.sede_reporte_id
  LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id
  WHERE m.es_movimiento_arqueo AND m.fecha_operativa >= periodo.ini AND m.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
)
SELECT CASE medio.medio_pago_id WHEN 1 THEN 'Efectivo' WHEN 2 THEN 'Tarjeta' WHEN 3 THEN 'Transferencia' WHEN 4 THEN 'Yape/Plin' ELSE 'Sin tipo' END AS medio_pago, SUM(medio.importe) AS total
FROM mov LATERAL VIEW explode(medios_pago) desglose AS medio
WHERE tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota')
GROUP BY ALL

-- @dataset ds_bal_resumen: Balance · cuadro de resumen
-- Cuadro de resumen de SGH: pagados y anulados por tipo de comprobante, ingresos y egresos por
-- concepto y devoluciones por medio de pago.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), mov AS (
  SELECT m.*, s.nombre AS sede, COALESCE(d.nombre, 'Sin cajero') AS cajero
  FROM gold.economia.fact_movimientos_caja m CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = m.sede_reporte_id
  LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id
  WHERE m.es_movimiento_arqueo AND m.fecha_operativa >= periodo.ini AND m.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
), conceptos AS (
  SELECT ingreso_egreso_id, COALESCE(concepto, 'Sin concepto') AS concepto, SUM(importe) AS total
  FROM gold.economia.conceptos_caja
  GROUP BY ALL
)
SELECT '1 · Pagados' AS seccion, COALESCE(tipo_comprobante, 'Sin tipo') AS detalle,
       COUNT(*) AS cantidad, SUM(importe_cobrado) AS total
FROM mov WHERE tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota') GROUP BY ALL
UNION ALL
SELECT '2 · Ingresos', COALESCE(c.concepto, 'Sin concepto'), COUNT(DISTINCT m.movimiento_id),
       SUM(COALESCE(c.total, m.importe_ingreso))
FROM mov m LEFT JOIN conceptos c ON c.ingreso_egreso_id = m.egreso_id
WHERE m.tipo_movimiento = 'ingreso' GROUP BY ALL
UNION ALL
SELECT '3 · Anuladas', COALESCE(tipo_comprobante, 'Sin tipo'), COUNT(*), SUM(importe_anulado)
FROM mov WHERE tipo_movimiento = 'anulacion' GROUP BY ALL
UNION ALL
SELECT '4 · Egresos', COALESCE(c.concepto, 'Sin concepto'), COUNT(DISTINCT m.movimiento_id),
       SUM(COALESCE(c.total, m.importe_egreso))
FROM mov m LEFT JOIN conceptos c ON c.ingreso_egreso_id = m.egreso_id
WHERE m.tipo_movimiento = 'egreso' GROUP BY ALL
UNION ALL
SELECT '5 · Devoluciones', CASE medio.medio_pago_id WHEN 1 THEN 'Efectivo' WHEN 2 THEN 'Tarjeta' WHEN 3 THEN 'Transferencia' WHEN 4 THEN 'Yape/Plin' ELSE 'Sin tipo' END, COUNT(*), SUM(medio.importe)
FROM mov LATERAL VIEW explode(medios_pago) desglose AS medio
WHERE tipo_movimiento = 'devolucion' GROUP BY ALL

-- @dataset ds_cam_detalle: Campaña de catarata y pterigión
-- Pacientes con catarata o pterigión diagnosticados en el rango, por su última atención y ojo.
-- Excluye los códigos de seguimiento Z48 y H59.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), diagnosticos AS (
  SELECT a.afiliacion_id, a.fecha_admision, a.ojo, a.codigo, a.descripcion_oftalmologica AS descripcion,
         a.profesional_id, a.encuentro_id, a.actividad_id, s.nombre AS sede,
         CASE WHEN translate(lower(a.descripcion_oftalmologica), 'áéíóúü', 'aeiouu') RLIKE '(^|[^a-z])catarata'
              THEN 'Catarata' ELSE 'Pterigión' END AS condicion
  FROM gold.atenciones.fact_actividad_clinica a CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = a.sede_cita_actual_id
  WHERE a.tipo_actividad = 'diagnostico' AND a.es_atencion_activa AND a.es_afiliacion_activa
    AND a.fecha_admision >= periodo.ini AND a.fecha_admision < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
    AND a.codigo NOT LIKE 'Z48%' AND a.codigo NOT LIKE 'H59%'
    AND translate(lower(a.descripcion_oftalmologica), 'áéíóúü', 'aeiouu') RLIKE '(^|[^a-z])(catarata|pterigion)'
), ultimos AS (
  SELECT * FROM diagnosticos
  QUALIFY DENSE_RANK() OVER (PARTITION BY afiliacion_id, condicion ORDER BY fecha_admision DESC) = 1
)
SELECT pa.numero_historia, pa.paciente, COALESCE(pa.documento, '') AS documento,
       CAST(floor(months_between(current_date(), pa.fecha_nacimiento) / 12) AS INT) AS edad,
       COALESCE(pa.telefono, '') AS telefono, COALESCE(pa.email, '') AS email,
       CASE WHEN COUNT(DISTINCT u.ojo) > 1 THEN 'AO' ELSE MAX(u.ojo) END AS ojo,
       concat_ws(' / ', sort_array(collect_set(concat(u.codigo, ' - ', u.descripcion)))) AS diagnostico,
       MAX(u.fecha_admision) AS ultima_atencion,
       MAX_BY(pr.nombre, struct(u.fecha_admision, u.encuentro_id, u.actividad_id)) AS medico,
       concat_ws(' / ', sort_array(collect_set(u.sede))) AS sede
FROM ultimos u
LEFT JOIN gold.admision.dim_paciente pa ON pa.afiliacion_id = u.afiliacion_id
LEFT JOIN gold.personal.dim_profesional pr ON pr.profesional_id = u.profesional_id
GROUP BY u.afiliacion_id, pa.numero_historia, pa.paciente, pa.documento, pa.fecha_nacimiento, pa.telefono, pa.email
ORDER BY ultima_atencion DESC, pa.paciente

-- @dataset ds_cam_kpis: Campaña de catarata y pterigión · indicadores
-- Pacientes del detalle: uno por fila.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
)
SELECT COUNT(DISTINCT a.afiliacion_id) AS pacientes
FROM gold.atenciones.fact_actividad_clinica a CROSS JOIN periodo
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = a.sede_cita_actual_id
WHERE a.tipo_actividad = 'diagnostico' AND a.es_atencion_activa AND a.es_afiliacion_activa
  AND a.fecha_admision >= periodo.ini AND a.fecha_admision < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
  AND a.codigo NOT LIKE 'Z48%' AND a.codigo NOT LIKE 'H59%'
  AND translate(lower(a.descripcion_oftalmologica), 'áéíóúü', 'aeiouu') RLIKE '(^|[^a-z])(catarata|pterigion)'

-- @dataset ds_cit_detalle: Citas por especialidad
-- Atenciones activas con su cita activa, agrupadas por médico como en SGH. El costo muestra
-- lo cobrado en la cuenta y, si no hay cobro, la tarifa del servicio.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), cobros AS (
  SELECT cuenta_id, SUM(importe_cuenta_citas) AS cobrado
  FROM gold.economia.fact_movimientos_caja
  WHERE tipo_movimiento = 'cobro_comprobante' AND es_comprobante_elegible_citas
  GROUP BY cuenta_id
)
SELECT COALESCE(pr.nombre, 'Sin médico') AS medico, cita.fecha_programada AS fecha, cita.hora_inicio AS hora,
       pa.numero_historia, pa.paciente, COALESCE(pa.telefono, '') AS telefono, co.nombre AS consultorio, cita.estado_cita AS estado,
       sv.nombre AS servicio, COALESCE(cb.cobrado, f.importe_arancel_catalogo_actual) AS costo,
       f.especialidad, s.nombre AS sede
FROM gold.atenciones.flujo_atenciones f
JOIN gold.agendamiento_medico.fact_citas cita ON cita.cita_id = f.cita_id
CROSS JOIN periodo
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = cita.sede_cita_actual_id
LEFT JOIN gold.personal.dim_profesional pr ON pr.profesional_id = cita.profesional_cita_actual_id
LEFT JOIN gold.configuracion.dim_consultorio co ON co.consultorio_id = cita.consultorio_cita_actual_id
LEFT JOIN gold.configuracion.dim_servicio sv ON sv.servicio_id = f.servicio_id
LEFT JOIN gold.admision.dim_paciente pa ON pa.afiliacion_id = f.afiliacion_id
LEFT JOIN cobros cb ON cb.cuenta_id = f.cuenta_id
WHERE f.es_atencion_activa AND cita.es_cita_activa
  AND cita.fecha_programada >= periodo.ini AND cita.fecha_programada < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
  AND (:especialidad = 'Todas' OR f.especialidad = :especialidad)
ORDER BY medico, fecha, hora

-- @dataset ds_cit_kpis: Citas por especialidad · indicadores
-- Citas y costo de las mismas filas del detalle.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), cobros AS (
  SELECT cuenta_id, SUM(importe_cuenta_citas) AS cobrado
  FROM gold.economia.fact_movimientos_caja
  WHERE tipo_movimiento = 'cobro_comprobante' AND es_comprobante_elegible_citas
  GROUP BY cuenta_id
)
SELECT COUNT(*) AS citas, SUM(COALESCE(cb.cobrado, f.importe_arancel_catalogo_actual)) AS costo
FROM gold.atenciones.flujo_atenciones f
JOIN gold.agendamiento_medico.fact_citas cita ON cita.cita_id = f.cita_id
CROSS JOIN periodo
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = cita.sede_cita_actual_id
LEFT JOIN cobros cb ON cb.cuenta_id = f.cuenta_id
WHERE f.es_atencion_activa AND cita.es_cita_activa
  AND cita.fecha_programada >= periodo.ini AND cita.fecha_programada < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
  AND (:especialidad = 'Todas' OR f.especialidad = :especialidad)

-- @dataset ds_con_detalle: Contratos de montura
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
)
SELECT c.fecha_emision AS fecha, c.numero_contrato, p.paciente, p.documento,
       c.importe_total AS total, c.importe_descuento AS descuento, c.importe_adelanto AS a_cuenta,
       c.saldo_contractual AS saldo, c.estado, s.nombre AS sede
FROM gold.farmacia.contratos_montura c CROSS JOIN periodo
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
LEFT JOIN gold.admision.dim_paciente p ON p.afiliacion_id = c.afiliacion_id
WHERE c.fecha_emision >= periodo.ini AND c.fecha_emision < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
ORDER BY c.fecha_emision, c.numero_contrato

-- @dataset ds_con_kpis: Contratos de montura · indicadores
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
)
-- Como el resumen de SGH: el saldo es lo generado en contratos activos menos lo pagado por su preventa cobrada.
-- El saldo contractual de cada contrato (total - adelanto - descuento) se ve en el detalle.
SELECT SUM(c.importe_generado) AS importe_generado, SUM(c.importe_pagado) AS importe_pagado,
       COALESCE(SUM(c.importe_generado), 0) - COALESCE(SUM(c.importe_pagado), 0) AS saldo
FROM gold.farmacia.contratos_montura c CROSS JOIN periodo
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = c.sede_id
WHERE c.fecha_emision >= periodo.ini AND c.fecha_emision < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)

-- @dataset ds_his_detalle: Historial de medicamentos
-- Consumo despachado al paciente en ventas completadas. Busca por historia, documento o nombre.
SELECT pa.numero_historia, pa.paciente, v.fecha_operativa AS fecha, v.almacen_actual AS almacen,
       COALESCE(v.codigo_venta, v.codigo_preventa) AS documento, l.codigo_producto_actual AS codigo,
       l.producto_actual AS producto, l.unidades AS cantidad, l.precio_unitario AS precio,
       l.importe_linea AS total, s.nombre AS sede
FROM gold.farmacia.fact_venta_farmacia v
JOIN gold.farmacia.fact_venta_linea l ON l.venta_id = v.venta_id
LEFT JOIN gold.admision.dim_paciente pa ON pa.afiliacion_id = v.afiliacion_id
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = v.sede_id_actual
WHERE v.es_completada AND v.afiliacion_id IS NOT NULL AND (:sede = 'Todas' OR s.nombre = :sede)
  AND (COALESCE(TRIM(:paciente), '') = '' OR instr(lower(COALESCE(CAST(pa.numero_historia AS STRING), '')), lower(TRIM(:paciente))) > 0 OR instr(lower(COALESCE(CAST(pa.documento AS STRING), '')), lower(TRIM(:paciente))) > 0 OR instr(lower(COALESCE(CAST(pa.paciente AS STRING), '')), lower(TRIM(:paciente))) > 0)
ORDER BY pa.paciente, v.fecha_operativa DESC, documento, l.item

-- @dataset ds_his_kpis: Historial de medicamentos · indicadores
SELECT SUM(l.importe_linea) AS total
FROM gold.farmacia.fact_venta_farmacia v
JOIN gold.farmacia.fact_venta_linea l ON l.venta_id = v.venta_id
LEFT JOIN gold.admision.dim_paciente pa ON pa.afiliacion_id = v.afiliacion_id
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = v.sede_id_actual
WHERE v.es_completada AND v.afiliacion_id IS NOT NULL AND (:sede = 'Todas' OR s.nombre = :sede)
  AND (COALESCE(TRIM(:paciente), '') = '' OR instr(lower(COALESCE(CAST(pa.numero_historia AS STRING), '')), lower(TRIM(:paciente))) > 0 OR instr(lower(COALESCE(CAST(pa.documento AS STRING), '')), lower(TRIM(:paciente))) > 0 OR instr(lower(COALESCE(CAST(pa.paciente AS STRING), '')), lower(TRIM(:paciente))) > 0)

-- @dataset ds_kar_detalle: Kardex
-- Saldo acumulado por almacén y producto: incluye los movimientos anteriores al rango.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), mov AS (
  SELECT k.*, w.almacen AS almacen, concat(pr.codigo_producto, ' · ', pr.nombre_producto) AS producto
  FROM gold.farmacia.fact_kardex k CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = k.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = k.almacen_id
  LEFT JOIN gold.farmacia.dim_producto pr ON pr.producto_id = k.producto_id
  WHERE k.linea_activa AND k.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:almacen_kardex = 'Todos' OR w.almacen = :almacen_kardex)
    AND (:producto_kardex = 'Todos' OR concat(pr.codigo_producto, ' · ', pr.nombre_producto) = :producto_kardex)
), saldos AS (
  SELECT *, SUM(delta_unidades) OVER (
    PARTITION BY almacen_id, producto_id ORDER BY movimiento_en, movimiento_id, linea_id
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS saldo
  FROM mov
)
SELECT almacen, producto, fecha_operativa AS fecha, numero_movimiento AS registro,
       tipo_documento, referencia_documento AS numero_documento, concepto,
       COALESCE(contraparte_almacen, '') AS origen_destino, COALESCE(lote, '') AS lote, fecha_vencimiento,
       entradas, salidas, saldo
FROM saldos CROSS JOIN periodo
WHERE fecha_operativa >= periodo.ini
ORDER BY almacen, producto, movimiento_en, movimiento_id, linea_id

-- @dataset ds_opt_almacenes: Almacenes
SELECT 'Todos' AS almacen UNION ALL
SELECT DISTINCT almacen FROM gold.farmacia.dim_almacen WHERE activo

-- @dataset ds_opt_cajeros: Cajeros
SELECT 'Todos' AS cajero UNION ALL
SELECT DISTINCT COALESCE(d.nombre, 'Sin cajero')
FROM gold.economia.fact_movimientos_caja m
LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id
WHERE m.es_movimiento_arqueo

-- @dataset ds_opt_especialidades: Especialidades
SELECT 'Todas' AS especialidad UNION ALL
SELECT DISTINCT especialidad FROM gold.atenciones.flujo_atenciones WHERE especialidad IS NOT NULL

-- @dataset ds_opt_productos: Productos con movimientos
SELECT 'Todos' AS producto UNION ALL
SELECT DISTINCT concat(pr.codigo_producto, ' · ', pr.nombre_producto)
FROM gold.farmacia.fact_kardex k
LEFT JOIN gold.farmacia.dim_producto pr ON pr.producto_id = k.producto_id
WHERE k.linea_activa AND pr.codigo_producto IS NOT NULL

-- @dataset ds_opt_riesgo: Riesgo
SELECT * FROM VALUES ('Todos'), ('Vencido'), ('Crítico'), ('Medio'), ('Preventivo') AS riesgo(riesgo)

-- @dataset ds_opt_sedes: Sedes
SELECT 'Todas' AS sede UNION ALL SELECT nombre FROM gold.configuracion.dim_sede

-- @dataset ds_sto_detalle: Stock de medicamentos
-- Último corte completo de inventario con el tipo de producto vigente.
-- El vencimiento solo aplica al tipo Medicamento: monturas y lunas traen fechas de relleno.
-- Saldo por producto del último corte completo de inventario.
SELECT w.almacen AS almacen, st.codigo_producto AS codigo, st.producto, COALESCE(st.presentacion, '') AS presentacion,
       st.unidades AS stock,
       s.nombre AS sede, st.fecha_operativa AS inventario_al
FROM gold.farmacia.stock_corte st
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = st.sede_id
LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = st.almacen_id
WHERE st.es_ultimo_corte_completo AND st.grano = 'producto' AND st.producto_activo AND st.unidades > 0
  AND (:sede = 'Todas' OR s.nombre = :sede) AND (:almacen_stock = 'Todos' OR w.almacen = :almacen_stock)
  AND (COALESCE(TRIM(:buscar_stock), '') = '' OR instr(lower(COALESCE(CAST(st.codigo_producto AS STRING), '')), lower(TRIM(:buscar_stock))) > 0 OR instr(lower(COALESCE(CAST(st.producto AS STRING), '')), lower(TRIM(:buscar_stock))) > 0)
ORDER BY almacen, codigo

-- @dataset ds_sto_kpis: Stock de medicamentos · indicadores
SELECT SUM(st.unidades) AS stock
FROM gold.farmacia.stock_corte st
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = st.sede_id
LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = st.almacen_id
WHERE st.es_ultimo_corte_completo AND st.grano = 'producto' AND st.producto_activo AND st.unidades > 0
  AND (:sede = 'Todas' OR s.nombre = :sede) AND (:almacen_stock = 'Todos' OR w.almacen = :almacen_stock)
  AND (COALESCE(TRIM(:buscar_stock), '') = '' OR instr(lower(COALESCE(CAST(st.codigo_producto AS STRING), '')), lower(TRIM(:buscar_stock))) > 0 OR instr(lower(COALESCE(CAST(st.producto AS STRING), '')), lower(TRIM(:buscar_stock))) > 0)

-- @dataset ds_ven_detalle: Ventas del día
-- Ventas cobradas en caja: venta directa sin comprobante, comprobante con pago activo o cuota pagada.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), ventas AS (
  SELECT f.*, w.almacen AS almacen_nombre
  FROM gold.farmacia.fact_venta_farmacia f
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = f.farmacia_id
  WHERE :almacen_ventas = 'Todos' OR w.almacen = :almacen_ventas
), por_comprobante AS (
  SELECT comprobante_id, MIN(named_struct('venta_id', venta_id, 'codigo_preventa', codigo_preventa,
           'afiliacion_id', afiliacion_id, 'sede_id', sede_id, 'almacen', almacen_nombre)) AS venta
  FROM ventas WHERE comprobante_id IS NOT NULL GROUP BY comprobante_id
), operaciones AS (
  SELECT codigo_preventa AS preventa, codigo_venta AS comprobante, vendedor_id AS cajero_id,
         afiliacion_id, sede_id, almacen_nombre AS almacen, venta_en AS cobro_en,
         fecha_operativa AS fecha_cobro, COALESCE(importe_venta, 0) AS total
  FROM ventas WHERE es_completada AND comprobante_id IS NULL
  UNION ALL
  SELECT x.venta.codigo_preventa, c.referencia_documento, c.cajero_id, x.venta.afiliacion_id,
         x.venta.sede_id, x.venta.almacen, c.cobro_farmacia_en, c.fecha_cobro_farmacia,
         CASE WHEN c.tipo_movimiento = 'cobro_cuota' THEN COALESCE(c.importe_cuota, 0)
              ELSE c.importe_pago_activo_sin_cuota END
  FROM gold.economia.fact_movimientos_caja c
  JOIN por_comprobante x ON x.comprobante_id = c.comprobante_id
  WHERE c.origen_comprobante_id = 2
    AND ((c.tipo_movimiento = 'cobro_comprobante' AND c.estado_comprobante_id <> 3 AND c.tiene_pago_activo_sin_cuota)
      OR (c.tipo_movimiento = 'cobro_cuota' AND c.es_cuota_pagada_farmacia))
)
SELECT o.preventa, o.comprobante, COALESCE(d.nombre, 'Sin cajero') AS cajero, pa.paciente,
       o.fecha_cobro AS fecha_cobranza, date_format(from_utc_timestamp(o.cobro_en, 'America/Lima'), 'HH:mm') AS hora, o.total,
       o.almacen, s.nombre AS sede
FROM operaciones o CROSS JOIN periodo
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = o.sede_id
LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = o.cajero_id
LEFT JOIN gold.admision.dim_paciente pa ON pa.afiliacion_id = o.afiliacion_id
WHERE o.fecha_cobro >= periodo.ini AND o.fecha_cobro < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)
ORDER BY o.cobro_en

-- @dataset ds_ven_kpis: Ventas del día · indicadores
-- Operaciones y total de las mismas filas del detalle.
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), ventas AS (
  SELECT f.*, w.almacen AS almacen_nombre
  FROM gold.farmacia.fact_venta_farmacia f
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = f.farmacia_id
  WHERE :almacen_ventas = 'Todos' OR w.almacen = :almacen_ventas
), por_comprobante AS (
  SELECT comprobante_id, MIN(named_struct('venta_id', venta_id, 'codigo_preventa', codigo_preventa,
           'afiliacion_id', afiliacion_id, 'sede_id', sede_id, 'almacen', almacen_nombre)) AS venta
  FROM ventas WHERE comprobante_id IS NOT NULL GROUP BY comprobante_id
), operaciones AS (
  SELECT codigo_preventa AS preventa, codigo_venta AS comprobante, vendedor_id AS cajero_id,
         afiliacion_id, sede_id, almacen_nombre AS almacen, venta_en AS cobro_en,
         fecha_operativa AS fecha_cobro, COALESCE(importe_venta, 0) AS total
  FROM ventas WHERE es_completada AND comprobante_id IS NULL
  UNION ALL
  SELECT x.venta.codigo_preventa, c.referencia_documento, c.cajero_id, x.venta.afiliacion_id,
         x.venta.sede_id, x.venta.almacen, c.cobro_farmacia_en, c.fecha_cobro_farmacia,
         CASE WHEN c.tipo_movimiento = 'cobro_cuota' THEN COALESCE(c.importe_cuota, 0)
              ELSE c.importe_pago_activo_sin_cuota END
  FROM gold.economia.fact_movimientos_caja c
  JOIN por_comprobante x ON x.comprobante_id = c.comprobante_id
  WHERE c.origen_comprobante_id = 2
    AND ((c.tipo_movimiento = 'cobro_comprobante' AND c.estado_comprobante_id <> 3 AND c.tiene_pago_activo_sin_cuota)
      OR (c.tipo_movimiento = 'cobro_cuota' AND c.es_cuota_pagada_farmacia))
)
SELECT COUNT(*) AS operaciones, SUM(o.total) AS total
FROM operaciones o CROSS JOIN periodo
LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = o.sede_id
WHERE o.fecha_cobro >= periodo.ini AND o.fecha_cobro < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede)

-- @dataset ds_vto_detalle: Medicamentos próximos a vencer
-- Último corte completo de inventario con el tipo de producto vigente.
-- El vencimiento solo aplica al tipo Medicamento: monturas y lunas traen fechas de relleno.
-- Lotes con saldo del último corte completo. Riesgo: crítico 0–89 días, medio 90–179 y
-- preventivo 180 o más; los vencidos se muestran aparte.
WITH lotes AS (
  SELECT w.almacen AS almacen, st.codigo_producto AS codigo, st.producto, COALESCE(st.presentacion, '') AS presentacion,
         COALESCE(st.lote, '') AS lote,
         st.unidades AS stock, st.fecha_vencimiento,
         CASE WHEN st.es_vencido THEN 0 ELSE st.dias_restantes END AS dias_restantes,
         CASE WHEN st.es_vencido THEN 'Vencido' WHEN st.nivel_riesgo = 'critical' THEN 'Crítico'
              WHEN st.nivel_riesgo = 'medium' THEN 'Medio' ELSE 'Preventivo' END AS riesgo,
         s.nombre AS sede
  FROM gold.farmacia.stock_corte st
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = st.sede_id
  LEFT JOIN gold.farmacia.dim_almacen w ON w.almacen_id = st.almacen_id
  WHERE st.es_ultimo_corte_completo AND st.grano = 'lote' AND st.producto_activo AND st.unidades > 0
    AND st.fecha_vencimiento IS NOT NULL AND (:sede = 'Todas' OR s.nombre = :sede)
    AND (:almacen_venc = 'Todos' OR w.almacen = :almacen_venc)
    AND (COALESCE(TRIM(:buscar_venc), '') = '' OR instr(lower(COALESCE(CAST(st.codigo_producto AS STRING), '')), lower(TRIM(:buscar_venc))) > 0 OR instr(lower(COALESCE(CAST(st.producto AS STRING), '')), lower(TRIM(:buscar_venc))) > 0)
)
SELECT * FROM lotes
WHERE :riesgo = 'Todos' OR riesgo = :riesgo
ORDER BY fecha_vencimiento, codigo, lote
