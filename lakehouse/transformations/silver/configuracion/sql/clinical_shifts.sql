-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REFRESH STREAMING TABLE clinical_shifts
COMMENT 'clinical_shifts con historial SCD 2 desde fotos confirmadas'
TBLPROPERTIES ('pipelines.reset.allowed' = 'false');

CREATE FLOW aplicar_clinical_shifts AS AUTO CDC INTO clinical_shifts
FROM SNAPSHOT (
  SELECT dato.`id`, dato.`clinical_department_id`, dato.`code`, dato.`name`, dato.`start_time`, dato.`end_time`, dato.`description`, dato.`period_id`, dato.`is_active`, dato.`created_at`, dato.`updated_at`, dato.`created_by`, dato.`updated_by`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
  FROM configuracion_clinical_shifts_calidad AS dato
  INNER JOIN configuracion_clinical_shifts_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE foto.completo AND foto.filas_rechazadas = 0
    AND foto.ingest_run_id = (SELECT version.ingest_run_id FROM current_snapshot_version())
)
WITH VERSION (
  SELECT struct(snapshot_at, ingest_run_id) AS version
  FROM configuracion_clinical_shifts_fotos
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
TRACK HISTORY ON `start_time`, `end_time`;
