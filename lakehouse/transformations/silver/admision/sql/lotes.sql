CREATE TEMPORARY VIEW admision_lotes_confirmados AS
WITH confirmaciones AS (
  SELECT run_id AS ingest_run_id, TRY_CAST(snapshot_at AS TIMESTAMP) AS snapshot_at
  FROM read_files(
    '${sgh.admision.control_path}/commits',
    format => 'json',
    pathGlobFilter => '*.json',
    schema => 'run_id STRING, snapshot_at STRING'
  )
  WHERE run_id RLIKE '^[0-9]+$' AND _metadata.file_name = concat(run_id, '.json')
), recibos AS (
  SELECT run_id AS ingest_run_id, TRY_CAST(snapshot_at AS TIMESTAMP) AS snapshot_at, tables
  FROM read_files(
    '${sgh.admision.control_path}/results',
    format => 'json',
    pathGlobFilter => '*.json',
    schema => 'run_id STRING, bundle STRING, status STRING, snapshot_at STRING, tables MAP<STRING, STRUCT<rows: BIGINT>>'
  )
  WHERE bundle = 'admision'
    AND status = 'succeeded'
    AND _metadata.file_name = concat(run_id, '.json')
    AND array_sort(map_keys(tables)) = array('affiliations', 'country', 'departments', 'district', 'document_type', 'ethnicity', 'instruction_level', 'language', 'marital_status', 'occupation', 'province', 'religion', 'sex')
    AND forall(map_values(tables), resultado -> resultado.rows IS NOT NULL AND resultado.rows >= 0)
)
SELECT confirmaciones.ingest_run_id, confirmaciones.snapshot_at, recibos.tables
FROM confirmaciones
INNER JOIN recibos USING (ingest_run_id, snapshot_at);
