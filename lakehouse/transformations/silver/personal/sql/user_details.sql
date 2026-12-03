-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REFRESH STREAMING TABLE user_details
COMMENT 'user_details con historial SCD 2 desde fotos confirmadas'
TBLPROPERTIES ('pipelines.reset.allowed' = 'false');

CREATE FLOW aplicar_user_details AS AUTO CDC INTO user_details
FROM SNAPSHOT (
  SELECT dato.`id`, dato.`name`, dato.`last_name`, dato.`phone`, dato.`rol_id`, dato.`birthdate`, dato.`profession_id`, dato.`updated_at`, dato.`is_active`, dato.`cmp`, dato.`rne`, dato.`college_id`, dato.`document_type_id`, dato.`document`, dato.`birth_date`, dato.`department_id`, dato.`province_id`, dato.`district_id`, dato.`address`, dato.`signature_name`, dato.`sex_id`, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
  FROM personal_user_details_calidad AS dato
  INNER JOIN personal_user_details_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE foto.completo AND foto.filas_rechazadas = 0
    AND foto.ingest_run_id = (SELECT version.ingest_run_id FROM current_snapshot_version())
)
WITH VERSION (
  SELECT struct(snapshot_at, ingest_run_id) AS version
  FROM personal_user_details_fotos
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
TRACK HISTORY ON `profession_id`, `is_active`;
