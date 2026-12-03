-- Consultas del dashboard caja. Cada una empieza con '-- @dataset <nombre>: <título>'.

-- @dataset ds_caj_anulaciones: Cajeros · últimas anulaciones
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
SELECT m.fecha_operativa AS fecha, m.referencia_documento AS comprobante,
       COALESCE(v.comprador, '') AS paciente,
       m.cajero, m.importe_anulado AS importe
FROM mov m LEFT JOIN gold.economia.dim_comprobante v ON v.comprobante_id = m.comprobante_id
WHERE m.tipo_movimiento = 'anulacion'
ORDER BY m.operacion_en DESC LIMIT 10

-- @dataset ds_caj_cajeros: Cajeros · cobros por cajero
-- Nombre del medio de pago con los mismos identificadores que usa SGH.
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
SELECT cajero, CASE medio.medio_pago_id WHEN 1 THEN 'Efectivo' WHEN 2 THEN 'Tarjeta' WHEN 3 THEN 'Transferencia' WHEN 4 THEN 'Yape/Plin' ELSE 'Sin tipo' END AS medio_pago, SUM(medio.importe) AS importe
FROM mov LATERAL VIEW explode(medios_pago) desglose AS medio
WHERE tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota') GROUP BY ALL

-- @dataset ds_caj_cuadre: Cajeros · cuadre
-- Cuadre del Arqueo: lo que suma en positivo y lo que resta en negativo.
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
  '1 Cobros', 'Suma', cobros,
  '2 Ingresos', 'Suma', ingresos,
  '3 Egresos', 'Resta', -egresos,
  '4 Devoluciones', 'Resta', -devoluciones,
  '5 Total recaudado', 'Total', cobros + ingresos - egresos - devoluciones
) AS (concepto, operacion, monto)
FROM totales

-- @dataset ds_caj_egresos: Cajeros · egresos por concepto
WITH periodo AS (
  SELECT CAST(:fechas.min AS DATE) AS ini,
         date_add(CAST(:fechas.max AS DATE), 1) AS fin
), mov AS (
  SELECT m.*, s.nombre AS sede, COALESCE(d.nombre, 'Sin cajero') AS cajero
  FROM gold.economia.fact_movimientos_caja m CROSS JOIN periodo
  LEFT JOIN gold.configuracion.dim_sede s ON s.sede_id = m.sede_reporte_id
  LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id
  WHERE m.es_movimiento_arqueo AND m.fecha_operativa >= periodo.ini AND m.fecha_operativa < periodo.fin AND (:sede = 'Todas' OR s.nombre = :sede) AND (:cajero = 'Todos' OR COALESCE(d.nombre, 'Sin cajero') = :cajero)
), por_concepto AS (
  SELECT COALESCE(c.concepto, 'Sin concepto') AS concepto, SUM(COALESCE(c.importe, m.importe_egreso)) AS importe
  FROM mov m
  LEFT JOIN gold.economia.conceptos_caja c ON c.ingreso_egreso_id = m.egreso_id
  WHERE m.tipo_movimiento = 'egreso'
  GROUP BY ALL
)
SELECT * FROM por_concepto ORDER BY importe DESC LIMIT 10

-- @dataset ds_caj_kpis: Cajeros · indicadores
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
-- Un comprobante de S/ 0 (cortesías y similares) no es un cobro: no cuenta ni baja el promedio.
SELECT COUNT_IF(tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota') AND importe_cobrado > 0) AS cobros,
       COALESCE(try_divide(SUM(importe_cobrado), COUNT_IF(tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota') AND importe_cobrado > 0)), 0) AS ticket,
       COUNT_IF(tipo_movimiento = 'anulacion') AS anulaciones,
       COALESCE(SUM(importe_ingreso), 0) AS ingresos,
       COALESCE(SUM(importe_devolucion), 0) AS devoluciones
FROM mov

-- @dataset ds_opt_cajeros: Cajeros
SELECT 'Todos' AS cajero UNION ALL
SELECT DISTINCT COALESCE(d.nombre, 'Sin cajero') FROM gold.economia.fact_movimientos_caja m
LEFT JOIN gold.personal.dim_profesional d ON d.profesional_id = m.cajero_id WHERE m.es_movimiento_arqueo

-- @dataset ds_opt_sedes: Sedes
SELECT 'Todas' AS sede UNION ALL SELECT nombre FROM gold.configuracion.dim_sede

-- @dataset ds_rec_horas: Recaudación · cobros por hora
-- Hora de Lima en la que se registran los cobros.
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
SELECT concat(left(date_format(from_utc_timestamp(operacion_en, 'America/Lima'), 'HH:mm'), 2), ':00') AS hora, COUNT(*) AS cobros
FROM mov WHERE tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota') AND importe_cobrado > 0 GROUP BY ALL

-- @dataset ds_rec_kpis: Recaudación · indicadores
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
SELECT COALESCE(SUM(importe_cobrado), 0) AS recaudacion,
       COALESCE(SUM(importe_anulado), 0) AS anulado,
       COALESCE(SUM(importe_egreso), 0) AS egresos,
       COALESCE(SUM(importe_cobrado - importe_egreso), 0) AS neto_caja
FROM mov

-- @dataset ds_rec_medios: Recaudación · por medio de pago
-- Nombre del medio de pago con los mismos identificadores que usa SGH.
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
SELECT CASE medio.medio_pago_id WHEN 1 THEN 'Efectivo' WHEN 2 THEN 'Tarjeta' WHEN 3 THEN 'Transferencia' WHEN 4 THEN 'Yape/Plin' ELSE 'Sin tipo' END AS medio_pago, SUM(medio.importe) AS importe
FROM mov LATERAL VIEW explode(medios_pago) desglose AS medio
WHERE tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota') GROUP BY ALL

-- @dataset ds_rec_sede: Recaudación · por sede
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
SELECT COALESCE(sede, 'Sin sede') AS sede, SUM(importe_cobrado) AS recaudacion
FROM mov WHERE tipo_movimiento IN ('cobro_comprobante', 'cobro_cuota') GROUP BY ALL
