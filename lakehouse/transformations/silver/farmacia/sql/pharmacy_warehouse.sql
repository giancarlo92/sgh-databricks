-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REFRESH STREAMING TABLE pharmacy_warehouse
COMMENT 'pharmacy_warehouse con historial SCD 2 desde fotos confirmadas'
TBLPROPERTIES ('pipelines.reset.allowed' = 'false');

CREATE FLOW aplicar_pharmacy_warehouse AS AUTO CDC INTO pharmacy_warehouse
FROM SNAPSHOT (
  SELECT dato.`id`, dato.`name`, dato.`local_type_id`, dato.`is_active`, dato.`created_at`, dato.`updated_at`, dato.`created_by`, dato.`updated_by`, dato.`branch_id`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
  FROM farmacia_pharmacy_warehouse_calidad AS dato
  INNER JOIN farmacia_pharmacy_warehouse_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE foto.completo AND foto.filas_rechazadas = 0
    AND foto.ingest_run_id = (SELECT version.ingest_run_id FROM current_snapshot_version())
)
WITH VERSION (
  SELECT struct(snapshot_at, ingest_run_id) AS version
  FROM farmacia_pharmacy_warehouse_fotos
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
TRACK HISTORY ON `branch_id`, `local_type_id`, `is_active`;
