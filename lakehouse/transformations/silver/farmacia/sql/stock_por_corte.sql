CREATE OR REPLACE TABLE silver.farmacia.stock_por_corte
USING DELTA
COMMENT 'Existencias por producto o lote en cada captura confirmada'
AS
WITH cambios AS (
  SELECT 'producto' AS grano, saldo.id, saldo.pharmacy_warehouse_id, saldo.product_id,
    CAST(NULL AS STRING) AS lot, CAST(NULL AS DATE) AS expiration_date,
    saldo.quantity, saldo.price, saldo.change_type, foto.snapshot_at, foto.ingest_run_id
  FROM farmacia_pharmacy_warehouse_stock_calidad AS saldo
  INNER JOIN farmacia_pharmacy_warehouse_stock_fotos AS foto USING (ingest_run_id)
  WHERE foto.completo AND size(saldo.motivos) = 0
  UNION ALL
  SELECT 'lote', saldo.id, saldo.pharmacy_warehouse_id, saldo.product_id, saldo.lot, saldo.expiration_date,
    saldo.quantity, saldo.price, saldo.change_type, foto.snapshot_at, foto.ingest_run_id
  FROM farmacia_pharmacy_warehouse_stock_detail_calidad AS saldo
  INNER JOIN farmacia_pharmacy_warehouse_stock_detail_fotos AS foto USING (ingest_run_id)
  WHERE foto.completo AND size(saldo.motivos) = 0
), intervalos AS (
  SELECT *,
    struct(snapshot_at, ingest_run_id) AS version_desde,
    LEAD(struct(snapshot_at, ingest_run_id)) OVER (
      PARTITION BY grano, id ORDER BY snapshot_at, ingest_run_id
    ) AS version_hasta
  FROM cambios
), lotes_validos AS (
  SELECT 'producto' AS grano, snapshot_at, ingest_run_id, filas_rechazadas
  FROM farmacia_pharmacy_warehouse_stock_fotos WHERE completo
  UNION ALL
  SELECT 'lote', snapshot_at, ingest_run_id, filas_rechazadas
  FROM farmacia_pharmacy_warehouse_stock_detail_fotos WHERE completo
), cortes AS (
  SELECT *, struct(snapshot_at, ingest_run_id) AS version_corte,
    SUM(filas_rechazadas) OVER (
      PARTITION BY grano ORDER BY snapshot_at, ingest_run_id
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS rechazos_hasta_corte
  FROM lotes_validos
)
SELECT corte.grano, saldo.id AS stock_id, saldo.pharmacy_warehouse_id, saldo.product_id,
  saldo.lot, saldo.expiration_date, saldo.quantity, saldo.price,
  corte.snapshot_at AS fecha_corte, corte.ingest_run_id AS lote_corte,
  saldo.ingest_run_id AS lote_saldo, corte.rechazos_hasta_corte
FROM cortes AS corte
INNER JOIN intervalos AS saldo ON corte.grano = saldo.grano
  AND saldo.version_desde <= corte.version_corte
  AND (saldo.version_hasta IS NULL OR corte.version_corte < saldo.version_hasta)
WHERE saldo.change_type = 'UPSERT';

-- COMMAND ----------

CREATE OR REPLACE TABLE silver.farmacia.cortes_stock
USING DELTA
COMMENT 'Calendario de cortes comunes de inventario, incluidos los cortes sin filas de saldo'
AS
SELECT
  producto.snapshot_at AS fecha_corte,
  producto.ingest_run_id AS lote_corte,
  -- Una brecha en el delta impide certificar los saldos de los cortes siguientes.
  COUNT_IF(NOT (
    producto.completo AND lote.completo
    AND producto.filas_rechazadas = 0 AND lote.filas_rechazadas = 0
  )) OVER (
    ORDER BY producto.snapshot_at, producto.ingest_run_id
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
  ) = 0 AS es_corte_completo
FROM farmacia_pharmacy_warehouse_stock_fotos AS producto
INNER JOIN farmacia_pharmacy_warehouse_stock_detail_fotos AS lote
  USING (ingest_run_id, snapshot_at);
