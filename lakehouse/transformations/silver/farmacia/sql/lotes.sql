-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE TEMPORARY VIEW farmacia_lotes_silver AS
WITH confirmaciones AS (
  SELECT run_id AS ingest_run_id, TRY_CAST(snapshot_at AS TIMESTAMP) AS snapshot_at
  FROM read_files(
    '${sgh.silver.control_path}/commits', format => 'json', pathGlobFilter => '*.json',
    schema => 'run_id STRING, snapshot_at STRING'
  )
  WHERE run_id RLIKE '^[0-9]+$' AND _metadata.file_name = concat(run_id, '.json')
), recibos AS (
  SELECT run_id AS ingest_run_id, TRY_CAST(snapshot_at AS TIMESTAMP) AS snapshot_at,
    base_run_id, tables
  FROM read_files(
    '${sgh.silver.control_path}/results', format => 'json', pathGlobFilter => '*.json',
    schema => 'run_id STRING, bundle STRING, status STRING, snapshot_at STRING, base_run_id STRING, tables MAP<STRING, STRUCT<rows: BIGINT>>'
  )
  WHERE bundle = 'farmacia' AND status = 'succeeded'
    AND _metadata.file_name = concat(run_id, '.json')
    AND array_sort(map_keys(tables)) = array('frame_contract', 'frame_contract_detail', 'pharmacy_dispensation_pre_sale', 'pharmacy_dispensation_pre_sale_detail', 'pharmacy_dispensation_prescription_type', 'pharmacy_dispensation_sale', 'pharmacy_dispensation_sale_detail', 'pharmacy_dispensation_sale_status', 'pharmacy_dispensation_sale_type', 'pharmacy_product', 'pharmacy_product_plan', 'pharmacy_product_type', 'pharmacy_warehouse', 'pharmacy_warehouse_concept_type', 'pharmacy_warehouse_document_type', 'pharmacy_warehouse_movement', 'pharmacy_warehouse_movement_detail', 'pharmacy_warehouse_stock', 'pharmacy_warehouse_stock_detail')
    AND forall(map_values(tables), resultado -> resultado.rows IS NOT NULL AND resultado.rows >= 0)
), secuencia AS (
  SELECT c.ingest_run_id, c.snapshot_at, r.tables, r.base_run_id,
    LAG(c.ingest_run_id) OVER (ORDER BY c.snapshot_at, c.ingest_run_id) AS lote_anterior
  FROM confirmaciones AS c
  INNER JOIN recibos AS r USING (ingest_run_id, snapshot_at)
), integridad AS (
  SELECT ingest_run_id, snapshot_at, tables,
    COUNT_IF(NOT (base_run_id <=> lote_anterior)) OVER (
      ORDER BY snapshot_at, ingest_run_id ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS saltos
  FROM secuencia
)
SELECT ingest_run_id, snapshot_at, tables
FROM integridad
WHERE saltos = 0;
