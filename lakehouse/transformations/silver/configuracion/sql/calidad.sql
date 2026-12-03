-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE TEMPORARY VIEW configuracion_branch_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`name`) AS `name`,
    TRIM(bronce.`address`) AS `address`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRIM(bronce.`phone`) AS `phone`,
    TRIM(bronce.`phone_alt`) AS `phone_alt`,
    TRIM(bronce.`email`) AS `email`,
    TRIM(bronce.`city`) AS `city`,
    TRIM(bronce.`region`) AS `region`,
    TRIM(bronce.`country`) AS `country`,
    TRIM(bronce.`letterhead_line`) AS `letterhead_line`,
    TRY_CAST(NULLIF(TRIM(bronce.`sort_order`), '') AS INT) AS `sort_order`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`is_active`, bronce.`created_at`, bronce.`sort_order`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.branch AS bronce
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
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `sort_order` IS NULL THEN 'campo_requerido:sort_order' END,
    CASE WHEN NULLIF(TRIM(_original.`sort_order`), '') IS NOT NULL AND `sort_order` IS NULL THEN 'tipo_invalido:sort_order' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW configuracion_branch_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_branch_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['branch'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['branch'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_clinical_departments_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`code`) AS `code`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.clinical_departments AS bronce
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
    CASE WHEN `code` IS NULL THEN 'campo_requerido:code' END,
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

CREATE TEMPORARY VIEW configuracion_clinical_departments_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_clinical_departments_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['clinical_departments'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['clinical_departments'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_clinical_specialties_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`clinical_department_id`), '') AS INT) AS `clinical_department_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`avg_attention_time`), '') AS INT) AS `avg_attention_time`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`clinical_department_id`, bronce.`avg_attention_time`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.clinical_specialties AS bronce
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
    CASE WHEN `clinical_department_id` IS NULL THEN 'campo_requerido:clinical_department_id' END,
    CASE WHEN NULLIF(TRIM(_original.`clinical_department_id`), '') IS NOT NULL AND `clinical_department_id` IS NULL THEN 'tipo_invalido:clinical_department_id' END,
    CASE WHEN `avg_attention_time` IS NULL THEN 'campo_requerido:avg_attention_time' END,
    CASE WHEN NULLIF(TRIM(_original.`avg_attention_time`), '') IS NOT NULL AND `avg_attention_time` IS NULL THEN 'tipo_invalido:avg_attention_time' END,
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

CREATE TEMPORARY VIEW configuracion_clinical_specialties_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_clinical_specialties_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['clinical_specialties'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['clinical_specialties'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_clinical_offices_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`code`) AS `code`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`clinical_specialty_id`), '') AS INT) AS `clinical_specialty_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`service_catalog_id`), '') AS INT) AS `service_catalog_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`clinical_office_group_id`), '') AS INT) AS `clinical_office_group_id`,
    struct(bronce.`id`, bronce.`clinical_specialty_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`service_catalog_id`, bronce.`clinical_office_group_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.clinical_offices AS bronce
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
    CASE WHEN `code` IS NULL THEN 'campo_requerido:code' END,
    CASE WHEN `name` IS NULL THEN 'campo_requerido:name' END,
    CASE WHEN NULLIF(TRIM(_original.`clinical_specialty_id`), '') IS NOT NULL AND `clinical_specialty_id` IS NULL THEN 'tipo_invalido:clinical_specialty_id' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NULLIF(TRIM(_original.`service_catalog_id`), '') IS NOT NULL AND `service_catalog_id` IS NULL THEN 'tipo_invalido:service_catalog_id' END,
    CASE WHEN NULLIF(TRIM(_original.`clinical_office_group_id`), '') IS NOT NULL AND `clinical_office_group_id` IS NULL THEN 'tipo_invalido:clinical_office_group_id' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW configuracion_clinical_offices_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_clinical_offices_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['clinical_offices'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['clinical_offices'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_clinical_shifts_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`clinical_department_id`), '') AS INT) AS `clinical_department_id`,
    TRIM(bronce.`code`) AS `code`,
    TRIM(bronce.`name`) AS `name`,
    NULLIF(TRIM(bronce.`start_time`), '') AS `start_time`,
    NULLIF(TRIM(bronce.`end_time`), '') AS `end_time`,
    TRIM(bronce.`description`) AS `description`,
    TRY_CAST(NULLIF(TRIM(bronce.`period_id`), '') AS INT) AS `period_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`clinical_department_id`, bronce.`period_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.clinical_shifts AS bronce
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
    CASE WHEN `clinical_department_id` IS NULL THEN 'campo_requerido:clinical_department_id' END,
    CASE WHEN NULLIF(TRIM(_original.`clinical_department_id`), '') IS NOT NULL AND `clinical_department_id` IS NULL THEN 'tipo_invalido:clinical_department_id' END,
    CASE WHEN `code` IS NULL THEN 'campo_requerido:code' END,
    CASE WHEN `name` IS NULL THEN 'campo_requerido:name' END,
    CASE WHEN `start_time` IS NULL THEN 'campo_requerido:start_time' END,
    CASE WHEN `start_time` IS NOT NULL AND NOT (`start_time` RLIKE '^(([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9]([.][0-9]{1,6})?)?|24:00(:00([.]0{1,6})?)?)$') THEN 'tipo_invalido:start_time' END,
    CASE WHEN `end_time` IS NULL THEN 'campo_requerido:end_time' END,
    CASE WHEN `end_time` IS NOT NULL AND NOT (`end_time` RLIKE '^(([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9]([.][0-9]{1,6})?)?|24:00(:00([.]0{1,6})?)?)$') THEN 'tipo_invalido:end_time' END,
    CASE WHEN `period_id` IS NULL THEN 'campo_requerido:period_id' END,
    CASE WHEN NULLIF(TRIM(_original.`period_id`), '') IS NOT NULL AND `period_id` IS NULL THEN 'tipo_invalido:period_id' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  filter(array(
    CASE WHEN NOT COALESCE((start_time IS NULL OR end_time IS NULL OR end_time > start_time), false) THEN 'horario_invertido' END
  ), motivo -> motivo IS NOT NULL) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW configuracion_clinical_shifts_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_clinical_shifts_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['clinical_shifts'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['clinical_shifts'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_financing_sources_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.financing_sources AS bronce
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

CREATE TEMPORARY VIEW configuracion_financing_sources_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_financing_sources_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['financing_sources'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['financing_sources'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_financing_source_rates_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`financing_source_id`), '') AS INT) AS `financing_source_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_plan_id`), '') AS INT) AS `product_plan_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`financing_source_id`, bronce.`product_plan_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.financing_source_rates AS bronce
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
    CASE WHEN `financing_source_id` IS NULL THEN 'campo_requerido:financing_source_id' END,
    CASE WHEN NULLIF(TRIM(_original.`financing_source_id`), '') IS NOT NULL AND `financing_source_id` IS NULL THEN 'tipo_invalido:financing_source_id' END,
    CASE WHEN `product_plan_id` IS NULL THEN 'campo_requerido:product_plan_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_plan_id`), '') IS NOT NULL AND `product_plan_id` IS NULL THEN 'tipo_invalido:product_plan_id' END,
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

CREATE TEMPORARY VIEW configuracion_financing_source_rates_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_financing_source_rates_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['financing_source_rates'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['financing_source_rates'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_product_plan_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_type_id`), '') AS INT) AS `payment_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`voucher_type_id`), '') AS INT) AS `voucher_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`payment_type_id`, bronce.`voucher_type_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.product_plan AS bronce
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
    CASE WHEN NULLIF(TRIM(_original.`payment_type_id`), '') IS NOT NULL AND `payment_type_id` IS NULL THEN 'tipo_invalido:payment_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`voucher_type_id`), '') IS NOT NULL AND `voucher_type_id` IS NULL THEN 'tipo_invalido:voucher_type_id' END,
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

CREATE TEMPORARY VIEW configuracion_product_plan_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_product_plan_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['product_plan'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['product_plan'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_service_catalog_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`code`) AS `code`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`cost_center_id`), '') AS INT) AS `cost_center_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_surgical_procedure`), '') AS BOOLEAN) AS `is_surgical_procedure`,
    struct(bronce.`id`, bronce.`cost_center_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`is_surgical_procedure`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.service_catalog AS bronce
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
    CASE WHEN `code` IS NULL THEN 'campo_requerido:code' END,
    CASE WHEN `name` IS NULL THEN 'campo_requerido:name' END,
    CASE WHEN NULLIF(TRIM(_original.`cost_center_id`), '') IS NOT NULL AND `cost_center_id` IS NULL THEN 'tipo_invalido:cost_center_id' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN `is_surgical_procedure` IS NULL THEN 'campo_requerido:is_surgical_procedure' END,
    CASE WHEN NULLIF(TRIM(_original.`is_surgical_procedure`), '') IS NOT NULL AND `is_surgical_procedure` IS NULL THEN 'tipo_invalido:is_surgical_procedure' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW configuracion_service_catalog_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_service_catalog_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['service_catalog'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['service_catalog'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_service_catalog_product_plan_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`service_catalog_id`), '') AS INT) AS `service_catalog_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_plan_id`), '') AS INT) AS `product_plan_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`price`), '') AS DECIMAL(10,2)) AS `price`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`service_catalog_id`, bronce.`product_plan_id`, bronce.`price`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.service_catalog_product_plan AS bronce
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
    CASE WHEN NULLIF(TRIM(_original.`service_catalog_id`), '') IS NOT NULL AND `service_catalog_id` IS NULL THEN 'tipo_invalido:service_catalog_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_plan_id`), '') IS NOT NULL AND `product_plan_id` IS NULL THEN 'tipo_invalido:product_plan_id' END,
    CASE WHEN (NULLIF(TRIM(_original.`price`), '') IS NOT NULL AND `price` IS NULL) OR length(regexp_extract(TRIM(_original.`price`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:price' END,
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

CREATE TEMPORARY VIEW configuracion_service_catalog_product_plan_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_service_catalog_product_plan_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['service_catalog_product_plan'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['service_catalog_product_plan'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_cie10_catalog_calidad AS
WITH tipada AS (
  SELECT
    TRIM(bronce.`code`) AS `code`,
    TRIM(bronce.`description`) AS `description`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRIM(bronce.`description_normalized`) AS `description_normalized`,
    struct(bronce.`is_active`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.cie10_catalog AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `code`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `code` IS NULL OR `code` = '' THEN 'clave_requerida:code' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `description` IS NULL THEN 'campo_requerido:description' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW configuracion_cie10_catalog_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_cie10_catalog_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['cie10_catalog'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['cie10_catalog'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_cie10_clinical_ophthalmological_calidad AS
WITH tipada AS (
  SELECT
    TRIM(bronce.`code`) AS `code`,
    TRIM(bronce.`description`) AS `description`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRIM(bronce.`description_normalized`) AS `description_normalized`,
    struct(bronce.`is_active`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.cie10_clinical_ophthalmological AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `code`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `code` IS NULL OR `code` = '' THEN 'clave_requerida:code' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `description` IS NULL THEN 'campo_requerido:description' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW configuracion_cie10_clinical_ophthalmological_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_cie10_clinical_ophthalmological_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['cie10_clinical_ophthalmological'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['cie10_clinical_ophthalmological'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_procedure_catalog_calidad AS
WITH tipada AS (
  SELECT
    TRIM(bronce.`code`) AS `code`,
    TRIM(bronce.`description`) AS `description`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRIM(bronce.`description_normalized`) AS `description_normalized`,
    struct(bronce.`is_active`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.procedure_catalog AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `code`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `code` IS NULL OR `code` = '' THEN 'clave_requerida:code' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `description` IS NULL THEN 'campo_requerido:description' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW configuracion_procedure_catalog_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_procedure_catalog_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['procedure_catalog'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['procedure_catalog'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW configuracion_cost_center_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.configuracion.cost_center AS bronce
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

CREATE TEMPORARY VIEW configuracion_cost_center_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM configuracion_cost_center_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['cost_center'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['cost_center'].rows AS completo
FROM configuracion_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);
