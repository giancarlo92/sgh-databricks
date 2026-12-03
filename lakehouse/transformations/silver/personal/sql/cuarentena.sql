-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
INSERT INTO silver.configuracion.cuarentena BY NAME
REPLACE WHERE modulo = 'personal' AND tabla IN ('user_details', 'user_clinical_specialties', 'profession', 'professional_college', 'roles')
WITH rechazos AS (
  SELECT 'user_details' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM personal_user_details_calidad AS dato
  INNER JOIN personal_user_details_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'user_details', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM personal_user_details_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'user_clinical_specialties' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM personal_user_clinical_specialties_calidad AS dato
  INNER JOIN personal_user_clinical_specialties_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'user_clinical_specialties', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM personal_user_clinical_specialties_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'profession' AS tabla, to_json(struct(dato.`profession_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM personal_profession_calidad AS dato
  INNER JOIN personal_profession_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'profession', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM personal_profession_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'professional_college' AS tabla, to_json(struct(dato.`college_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM personal_professional_college_calidad AS dato
  INNER JOIN personal_professional_college_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'professional_college', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM personal_professional_college_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'roles' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM personal_roles_calidad AS dato
  INNER JOIN personal_roles_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'roles', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM personal_roles_fotos
  WHERE NOT completo
), agrupados AS (
  SELECT tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas,
    COUNT(*) AS ocurrencias
  FROM rechazos
  GROUP BY tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas
)
SELECT sha2(to_json(struct(tabla, clave, ingest_run_id, _source_file, motivos, filas_esperadas, filas_recibidas)), 256) AS id_rechazo,
  tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas, ocurrencias,
  'personal' AS modulo
FROM agrupados;
