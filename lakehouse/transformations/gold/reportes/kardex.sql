-- :almacen_id y :producto_id son enteros. :desde y :hasta son fechas Lima inclusivas.
WITH movimientos AS (
  SELECT *
  FROM gold.farmacia.fact_kardex
  WHERE almacen_id = CAST(:almacen_id AS INT)
    AND producto_id = CAST(:producto_id AS INT)
    AND fecha_operativa <= CAST(:hasta AS DATE)
), apertura AS (
  SELECT COALESCE(SUM(delta_unidades), 0) AS saldo_inicial
  FROM movimientos
  WHERE fecha_operativa < CAST(:desde AS DATE)
), periodo AS (
  SELECT
    movimiento.*,
    SUM(delta_unidades) OVER (
      ORDER BY movimiento_en, movimiento_id, linea_id
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS delta_acumulado
  FROM movimientos AS movimiento
  WHERE fecha_operativa >= CAST(:desde AS DATE)
)
SELECT
  'saldo_inicial' AS tipo_fila,
  CAST(:almacen_id AS INT) AS almacen_id,
  CAST(:producto_id AS INT) AS producto_id,
  NULL AS movimiento_id,
  NULL AS linea_id,
  NULL AS movimiento_en,
  NULL AS fecha_operativa,
  NULL AS numero_movimiento,
  NULL AS tipo_movimiento,
  CAST(0 AS BIGINT) AS entradas,
  CAST(0 AS BIGINT) AS salidas,
  CAST(0 AS BIGINT) AS delta_unidades,
  apertura.saldo_inicial,
  apertura.saldo_inicial AS saldo_acumulado,
  NULL AS tipo_documento,
  NULL AS referencia_documento,
  NULL AS concepto,
  NULL AS contraparte_almacen,
  NULL AS contraparte_afiliacion_id,
  NULL AS lote,
  NULL AS fecha_vencimiento,
  NULL AS registro_sanitario
FROM apertura
WHERE CAST(:desde AS DATE) <= CAST(:hasta AS DATE)
UNION ALL
SELECT
  'movimiento',
  periodo.almacen_id,
  periodo.producto_id,
  periodo.movimiento_id,
  periodo.linea_id,
  periodo.movimiento_en,
  periodo.fecha_operativa,
  periodo.numero_movimiento,
  periodo.tipo_movimiento,
  periodo.entradas,
  periodo.salidas,
  periodo.delta_unidades,
  NULL,
  apertura.saldo_inicial + periodo.delta_acumulado,
  periodo.tipo_documento,
  periodo.referencia_documento,
  periodo.concepto,
  periodo.contraparte_almacen,
  periodo.contraparte_afiliacion_id,
  periodo.lote,
  periodo.fecha_vencimiento,
  periodo.registro_sanitario
FROM periodo
CROSS JOIN apertura
ORDER BY movimiento_en NULLS FIRST, movimiento_id, linea_id;
