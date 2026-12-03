-- :almacen_id es el ID de la farmacia de la venta. :desde y :hasta son fechas Lima inclusivas.
WITH ventas_farmacia AS (
  SELECT *
  FROM gold.farmacia.fact_venta_farmacia
  WHERE farmacia_id = CAST(:almacen_id AS INT)
), ventas_por_comprobante AS (
  -- Elegir una venta por comprobante evita repetir el cobro cuando hay varias vinculadas.
  SELECT
    comprobante_id,
    COUNT(*) AS ventas_vinculadas,
    MIN(named_struct(
      'venta_id', venta_id,
      'codigo_preventa', codigo_preventa,
      'afiliacion_id', afiliacion_id,
      'farmacia_id', farmacia_id,
      'sede_id', sede_id
    )) AS venta
  FROM ventas_farmacia
  WHERE comprobante_id IS NOT NULL
  GROUP BY comprobante_id
), operaciones AS (
  SELECT
    concat('venta_directa:', CAST(venta_id AS STRING)) AS operacion_id,
    'venta_directa' AS tipo_operacion,
    venta_id,
    comprobante_id,
    CAST(NULL AS INT) AS cuota_id,
    farmacia_id,
    sede_id,
    CAST(NULL AS INT) AS sede_caja_id,
    afiliacion_id,
    vendedor_id AS cajero_id,
    CAST(NULL AS STRING) AS codigo_preventa,
    codigo_venta AS referencia_documento,
    CAST(NULL AS INT) AS estado_comprobante_id,
    CAST(NULL AS BIGINT) AS ventas_vinculadas,
    venta_en AS cobro_en,
    fecha_operativa AS fecha_cobro,
    COALESCE(importe_venta, 0) AS importe_cobrado
  FROM ventas_farmacia
  WHERE es_completada AND comprobante_id IS NULL

  UNION ALL

  SELECT
    caja.movimiento_id,
    caja.tipo_movimiento,
    vinculo.venta.venta_id,
    caja.comprobante_id,
    caja.cuota_id,
    vinculo.venta.farmacia_id,
    vinculo.venta.sede_id,
    caja.sede_id,
    vinculo.venta.afiliacion_id,
    caja.cajero_id,
    vinculo.venta.codigo_preventa,
    caja.referencia_documento,
    caja.estado_comprobante_id,
    vinculo.ventas_vinculadas,
    caja.cobro_farmacia_en,
    caja.fecha_cobro_farmacia,
    CASE WHEN caja.tipo_movimiento = 'cobro_cuota' THEN COALESCE(caja.importe_cuota, 0)
      ELSE caja.importe_pago_activo_sin_cuota END
  FROM gold.economia.fact_movimientos_caja AS caja
  INNER JOIN ventas_por_comprobante AS vinculo ON vinculo.comprobante_id = caja.comprobante_id
  WHERE caja.origen_comprobante_id = 2
    AND (
      (caja.tipo_movimiento = 'cobro_comprobante'
        AND caja.estado_comprobante_id <> 3
        AND caja.tiene_pago_activo_sin_cuota)
      OR (caja.tipo_movimiento = 'cobro_cuota' AND caja.es_cuota_pagada_farmacia)
    )
)
SELECT
  operaciones.*,
  COUNT(*) OVER () AS total_operaciones,
  SUM(importe_cobrado) OVER () AS importe_total
FROM operaciones
WHERE fecha_cobro BETWEEN CAST(:desde AS DATE) AND CAST(:hasta AS DATE)
ORDER BY cobro_en, operacion_id;
