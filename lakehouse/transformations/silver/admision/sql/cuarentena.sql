INSERT INTO silver.configuracion.cuarentena BY NAME
REPLACE WHERE modulo = 'admision'
WITH rechazos AS (
  SELECT tabla, CAST(id AS STRING) AS clave, ingest_run_id, snapshot_at, _source_file, motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM admision_catalogos_calidad
  WHERE size(motivos) > 0
  UNION ALL
  SELECT tabla, NULL, ingest_run_id, snapshot_at, NULL, array('foto_incompleta'),
    filas_esperadas, filas_recibidas
  FROM admision_catalogos_lotes
  WHERE NOT completo
  UNION ALL
  SELECT 'affiliations', CASE WHEN id RLIKE '^[0-9a-f]{64}$' THEN id END, ingest_run_id, snapshot_at,
    _source_file, motivos, NULL, NULL
  FROM admision_afiliaciones_calidad
  WHERE lote_visible AND tiene_fila AND size(motivos) > 0
), contabilizados AS (
  SELECT tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas,
    COUNT(*) AS ocurrencias
  FROM rechazos
  GROUP BY tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas
)
SELECT sha2(to_json(struct(tabla, clave, ingest_run_id, _source_file, motivos, filas_esperadas, filas_recibidas)), 256)
    AS id_rechazo,
  tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas, ocurrencias,
  'admision' AS modulo
FROM contabilizados;
