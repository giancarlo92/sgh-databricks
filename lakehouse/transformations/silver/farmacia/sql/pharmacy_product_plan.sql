-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REFRESH STREAMING TABLE pharmacy_product_plan
COMMENT 'pharmacy_product_plan con historial SCD 2 desde fotos confirmadas'
TBLPROPERTIES ('pipelines.reset.allowed' = 'false');

CREATE FLOW aplicar_pharmacy_product_plan AS AUTO CDC INTO pharmacy_product_plan
FROM SNAPSHOT (
  SELECT dato.`id`, dato.`product_id`, dato.`product_plan_id`, dato.`unit_price`, dato.`is_active`, dato.`created_at`, dato.`updated_at`, dato.`created_by`, dato.`updated_by`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
  FROM farmacia_pharmacy_product_plan_calidad AS dato
  INNER JOIN farmacia_pharmacy_product_plan_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE foto.completo AND foto.filas_rechazadas = 0
    AND foto.ingest_run_id = (SELECT version.ingest_run_id FROM current_snapshot_version())
)
WITH VERSION (
  SELECT struct(snapshot_at, ingest_run_id) AS version
  FROM farmacia_pharmacy_product_plan_fotos
  WHERE completo AND filas_rechazadas = 0
    AND (
      NOT EXISTS (SELECT 1 FROM last_snapshot_version())
      OR struct(snapshot_at, ingest_run_id) > (SELECT version FROM last_snapshot_version())
    )
  ORDER BY snapshot_at, ingest_run_id
  LIMIT 1
)
KEYS (`id`)
STORED AS SCD TYPE 2
TRACK HISTORY ON `unit_price`, `is_active`;
