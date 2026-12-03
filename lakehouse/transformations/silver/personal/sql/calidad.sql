-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE TEMPORARY VIEW personal_user_details_calidad AS
WITH tipada AS (
  SELECT
    NULLIF(TRIM(bronce.`id`), '') AS `id`,
    TRIM(bronce.`name`) AS `name`,
    TRIM(bronce.`last_name`) AS `last_name`,
    TRIM(bronce.`phone`) AS `phone`,
    TRY_CAST(NULLIF(TRIM(bronce.`rol_id`), '') AS INT) AS `rol_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`birthdate`), '') AS DATE) AS `birthdate`,
    TRY_CAST(NULLIF(TRIM(bronce.`profession_id`), '') AS INT) AS `profession_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRIM(bronce.`cmp`) AS `cmp`,
    TRIM(bronce.`rne`) AS `rne`,
    TRY_CAST(NULLIF(TRIM(bronce.`college_id`), '') AS INT) AS `college_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`document_type_id`), '') AS INT) AS `document_type_id`,
    TRIM(bronce.`document`) AS `document`,
    TRY_CAST(NULLIF(TRIM(bronce.`birth_date`), '') AS DATE) AS `birth_date`,
    TRY_CAST(NULLIF(TRIM(bronce.`department_id`), '') AS INT) AS `department_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`province_id`), '') AS INT) AS `province_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`district_id`), '') AS INT) AS `district_id`,
    TRIM(bronce.`address`) AS `address`,
    TRIM(bronce.`signature_name`) AS `signature_name`,
    TRY_CAST(NULLIF(TRIM(bronce.`sex_id`), '') AS INT) AS `sex_id`,
    struct(bronce.`rol_id`, bronce.`birthdate`, bronce.`profession_id`, bronce.`updated_at`, bronce.`is_active`, bronce.`college_id`, bronce.`document_type_id`, bronce.`birth_date`, bronce.`department_id`, bronce.`province_id`, bronce.`district_id`, bronce.`sex_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.personal.user_details AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `id` IS NULL OR `id` = '' THEN 'clave_requerida:id' END,
    CASE WHEN `id` IS NOT NULL AND NOT (lower(`id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `rol_id` IS NULL THEN 'campo_requerido:rol_id' END,
    CASE WHEN NULLIF(TRIM(_original.`rol_id`), '') IS NOT NULL AND `rol_id` IS NULL THEN 'tipo_invalido:rol_id' END,
    CASE WHEN NULLIF(TRIM(_original.`birthdate`), '') IS NOT NULL AND `birthdate` IS NULL THEN 'tipo_invalido:birthdate' END,
    CASE WHEN `profession_id` IS NULL THEN 'campo_requerido:profession_id' END,
    CASE WHEN NULLIF(TRIM(_original.`profession_id`), '') IS NOT NULL AND `profession_id` IS NULL THEN 'tipo_invalido:profession_id' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`college_id`), '') IS NOT NULL AND `college_id` IS NULL THEN 'tipo_invalido:college_id' END,
    CASE WHEN NULLIF(TRIM(_original.`document_type_id`), '') IS NOT NULL AND `document_type_id` IS NULL THEN 'tipo_invalido:document_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`birth_date`), '') IS NOT NULL AND `birth_date` IS NULL THEN 'tipo_invalido:birth_date' END,
    CASE WHEN NULLIF(TRIM(_original.`department_id`), '') IS NOT NULL AND `department_id` IS NULL THEN 'tipo_invalido:department_id' END,
    CASE WHEN NULLIF(TRIM(_original.`province_id`), '') IS NOT NULL AND `province_id` IS NULL THEN 'tipo_invalido:province_id' END,
    CASE WHEN NULLIF(TRIM(_original.`district_id`), '') IS NOT NULL AND `district_id` IS NULL THEN 'tipo_invalido:district_id' END,
    CASE WHEN NULLIF(TRIM(_original.`sex_id`), '') IS NOT NULL AND `sex_id` IS NULL THEN 'tipo_invalido:sex_id' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW personal_user_details_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM personal_user_details_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['user_details'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['user_details'].rows AS completo
FROM personal_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW personal_user_clinical_specialties_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    NULLIF(TRIM(bronce.`user_id`), '') AS `user_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`clinical_specialty_id`), '') AS INT) AS `clinical_specialty_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`clinical_specialty_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.personal.user_clinical_specialties AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `id` IS NULL THEN 'clave_requerida:id' END,
    CASE WHEN NULLIF(TRIM(_original.`id`), '') IS NOT NULL AND `id` IS NULL THEN 'tipo_invalido:id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `user_id` IS NULL THEN 'campo_requerido:user_id' END,
    CASE WHEN `user_id` IS NOT NULL AND NOT (lower(`user_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:user_id' END,
    CASE WHEN `clinical_specialty_id` IS NULL THEN 'campo_requerido:clinical_specialty_id' END,
    CASE WHEN NULLIF(TRIM(_original.`clinical_specialty_id`), '') IS NOT NULL AND `clinical_specialty_id` IS NULL THEN 'tipo_invalido:clinical_specialty_id' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW personal_user_clinical_specialties_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM personal_user_clinical_specialties_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['user_clinical_specialties'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['user_clinical_specialties'].rows AS completo
FROM personal_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW personal_profession_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`profession_id`), '') AS INT) AS `profession_id`,
    TRIM(bronce.`profession_name`) AS `profession_name`,
    TRY_CAST(NULLIF(TRIM(bronce.`college_id`), '') AS INT) AS `college_id`,
    struct(bronce.`profession_id`, bronce.`college_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.personal.profession AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `profession_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `profession_id` IS NULL THEN 'clave_requerida:profession_id' END,
    CASE WHEN NULLIF(TRIM(_original.`profession_id`), '') IS NOT NULL AND `profession_id` IS NULL THEN 'tipo_invalido:profession_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `profession_name` IS NULL THEN 'campo_requerido:profession_name' END,
    CASE WHEN NULLIF(TRIM(_original.`college_id`), '') IS NOT NULL AND `college_id` IS NULL THEN 'tipo_invalido:college_id' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW personal_profession_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM personal_profession_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['profession'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['profession'].rows AS completo
FROM personal_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW personal_professional_college_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`college_id`), '') AS INT) AS `college_id`,
    TRIM(bronce.`college_name`) AS `college_name`,
    struct(bronce.`college_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.personal.professional_college AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `college_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `college_id` IS NULL THEN 'clave_requerida:college_id' END,
    CASE WHEN NULLIF(TRIM(_original.`college_id`), '') IS NOT NULL AND `college_id` IS NULL THEN 'tipo_invalido:college_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `college_name` IS NULL THEN 'campo_requerido:college_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW personal_professional_college_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM personal_professional_college_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['professional_college'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['professional_college'].rows AS completo
FROM personal_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW personal_roles_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`name`) AS `name`,
    TRIM(bronce.`description`) AS `description`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.personal.roles AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `id` IS NULL THEN 'clave_requerida:id' END,
    CASE WHEN NULLIF(TRIM(_original.`id`), '') IS NOT NULL AND `id` IS NULL THEN 'tipo_invalido:id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `name` IS NULL THEN 'campo_requerido:name' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW personal_roles_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM personal_roles_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['roles'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['roles'].rows AS completo
FROM personal_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);
