-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE TEMPORARY VIEW economia_cash_register_calidad AS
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
    TRY_CAST(NULLIF(TRIM(bronce.`branch_id`), '') AS INT) AS `branch_id`,
    struct(bronce.`id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`branch_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.economia.cash_register AS bronce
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
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN `branch_id` IS NULL THEN 'campo_requerido:branch_id' END,
    CASE WHEN NULLIF(TRIM(_original.`branch_id`), '') IS NOT NULL AND `branch_id` IS NULL THEN 'tipo_invalido:branch_id' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW economia_cash_register_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_cash_register_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['cash_register'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['cash_register'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_cash_register_management_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`cash_register_id`), '') AS INT) AS `cash_register_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`cash_register_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.economia.cash_register_management AS bronce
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
    CASE WHEN NULLIF(TRIM(_original.`id`), '') IS NOT NULL AND `id` IS NULL THEN 'tipo_invalido:id' END,
    CASE WHEN NOT COALESCE(change_type IN ('UPSERT', 'DELETE'), false) THEN 'operacion_invalida' END
  ), motivo -> motivo IS NOT NULL), CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN `cash_register_id` IS NULL THEN 'campo_requerido:cash_register_id' END,
    CASE WHEN NULLIF(TRIM(_original.`cash_register_id`), '') IS NOT NULL AND `cash_register_id` IS NULL THEN 'tipo_invalido:cash_register_id' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW economia_cash_register_management_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_cash_register_management_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['cash_register_management'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['cash_register_management'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_cash_in_out_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`commission_agent_id`), '') AS INT) AS `commission_agent_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(10,2)) AS `total`,
    TRY_CAST(NULLIF(TRIM(bronce.`cash_register_id`), '') AS INT) AS `cash_register_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`cash_register_management_id`), '') AS INT) AS `cash_register_management_id`,
    TRIM(bronce.`observations`) AS `observations`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`in_out_type_id`), '') AS SMALLINT) AS `in_out_type_id`,
    struct(bronce.`id`, bronce.`commission_agent_id`, bronce.`total`, bronce.`cash_register_id`, bronce.`cash_register_management_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`in_out_type_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.economia.cash_in_out AS bronce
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
    CASE WHEN NULLIF(TRIM(_original.`id`), '') IS NOT NULL AND `id` IS NULL THEN 'tipo_invalido:id' END,
    CASE WHEN NOT COALESCE(change_type IN ('UPSERT', 'DELETE'), false) THEN 'operacion_invalida' END
  ), motivo -> motivo IS NOT NULL), CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN `commission_agent_id` IS NULL THEN 'campo_requerido:commission_agent_id' END,
    CASE WHEN NULLIF(TRIM(_original.`commission_agent_id`), '') IS NOT NULL AND `commission_agent_id` IS NULL THEN 'tipo_invalido:commission_agent_id' END,
    CASE WHEN `total` IS NULL THEN 'campo_requerido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:total' END,
    CASE WHEN `cash_register_id` IS NULL THEN 'campo_requerido:cash_register_id' END,
    CASE WHEN NULLIF(TRIM(_original.`cash_register_id`), '') IS NOT NULL AND `cash_register_id` IS NULL THEN 'tipo_invalido:cash_register_id' END,
    CASE WHEN `cash_register_management_id` IS NULL THEN 'campo_requerido:cash_register_management_id' END,
    CASE WHEN NULLIF(TRIM(_original.`cash_register_management_id`), '') IS NOT NULL AND `cash_register_management_id` IS NULL THEN 'tipo_invalido:cash_register_management_id' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NULLIF(TRIM(_original.`in_out_type_id`), '') IS NOT NULL AND `in_out_type_id` IS NULL THEN 'tipo_invalido:in_out_type_id' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW economia_cash_in_out_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_cash_in_out_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['cash_in_out'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['cash_in_out'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_cash_in_out_detail_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`cash_in_out_id`), '') AS INT) AS `cash_in_out_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`concept_id`), '') AS INT) AS `concept_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`quantity`), '') AS INT) AS `quantity`,
    TRY_CAST(NULLIF(TRIM(bronce.`unit_price`), '') AS DECIMAL(10,2)) AS `unit_price`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(10,2)) AS `total`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`cash_in_out_id`, bronce.`concept_id`, bronce.`quantity`, bronce.`unit_price`, bronce.`total`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.economia.cash_in_out_detail AS bronce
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
    CASE WHEN NULLIF(TRIM(_original.`id`), '') IS NOT NULL AND `id` IS NULL THEN 'tipo_invalido:id' END,
    CASE WHEN NOT COALESCE(change_type IN ('UPSERT', 'DELETE'), false) THEN 'operacion_invalida' END
  ), motivo -> motivo IS NOT NULL), CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN `cash_in_out_id` IS NULL THEN 'campo_requerido:cash_in_out_id' END,
    CASE WHEN NULLIF(TRIM(_original.`cash_in_out_id`), '') IS NOT NULL AND `cash_in_out_id` IS NULL THEN 'tipo_invalido:cash_in_out_id' END,
    CASE WHEN `concept_id` IS NULL THEN 'campo_requerido:concept_id' END,
    CASE WHEN NULLIF(TRIM(_original.`concept_id`), '') IS NOT NULL AND `concept_id` IS NULL THEN 'tipo_invalido:concept_id' END,
    CASE WHEN `quantity` IS NULL THEN 'campo_requerido:quantity' END,
    CASE WHEN NULLIF(TRIM(_original.`quantity`), '') IS NOT NULL AND `quantity` IS NULL THEN 'tipo_invalido:quantity' END,
    CASE WHEN `unit_price` IS NULL THEN 'campo_requerido:unit_price' END,
    CASE WHEN (NULLIF(TRIM(_original.`unit_price`), '') IS NOT NULL AND `unit_price` IS NULL) OR length(regexp_extract(TRIM(_original.`unit_price`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:unit_price' END,
    CASE WHEN `total` IS NULL THEN 'campo_requerido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:total' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW economia_cash_in_out_detail_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_cash_in_out_detail_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['cash_in_out_detail'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['cash_in_out_detail'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_cash_in_out_concept_calidad AS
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
    TRY_CAST(NULLIF(TRIM(bronce.`in_out_type_id`), '') AS SMALLINT) AS `in_out_type_id`,
    struct(bronce.`id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`in_out_type_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.economia.cash_in_out_concept AS bronce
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
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NULLIF(TRIM(_original.`in_out_type_id`), '') IS NOT NULL AND `in_out_type_id` IS NULL THEN 'tipo_invalido:in_out_type_id' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW economia_cash_in_out_concept_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_cash_in_out_concept_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['cash_in_out_concept'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['cash_in_out_concept'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_payment_voucher_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`voucher_type_id`), '') AS INT) AS `voucher_type_id`,
    TRIM(bronce.`serie_number`) AS `serie_number`,
    TRIM(bronce.`voucher_number`) AS `voucher_number`,
    TRIM(bronce.`voucher_code`) AS `voucher_code`,
    TRY_CAST(NULLIF(TRIM(bronce.`cash_register_id`), '') AS INT) AS `cash_register_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`cash_register_management_id`), '') AS INT) AS `cash_register_management_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`issue_date`), '') AS DATE) AS `issue_date`,
    TRY_CAST(NULLIF(TRIM(bronce.`affiliation_id`), '') AS INT) AS `affiliation_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`buyer_id`), '') AS INT) AS `buyer_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`sub_total`), '') AS DECIMAL(22,6)) AS `sub_total`,
    TRY_CAST(NULLIF(TRIM(bronce.`tax`), '') AS DECIMAL(22,6)) AS `tax`,
    TRY_CAST(NULLIF(TRIM(bronce.`discount`), '') AS DECIMAL(22,6)) AS `discount`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(22,6)) AS `total`,
    NULLIF(TRIM(bronce.`discount_user_id`), '') AS `discount_user_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`original_total`), '') AS DECIMAL(22,6)) AS `original_total`,
    TRIM(bronce.`observations`) AS `observations`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_type_id`), '') AS INT) AS `payment_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`installment_count`), '') AS INT) AS `installment_count`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_modality_type_id`), '') AS INT) AS `payment_modality_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`fractionation_modality_type_id`), '') AS INT) AS `fractionation_modality_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_plan_id`), '') AS INT) AS `product_plan_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`voucher_status_type_id`), '') AS INT) AS `voucher_status_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`pharmacy_id`), '') AS INT) AS `pharmacy_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`account_number`), '') AS INT) AS `account_number`,
    TRIM(bronce.`patient_or_buyer_full_name`) AS `patient_or_buyer_full_name`,
    TRIM(bronce.`external_buyer_full_name`) AS `external_buyer_full_name`,
    TRY_CAST(NULLIF(TRIM(bronce.`pay_by_external_buyer`), '') AS SMALLINT) AS `pay_by_external_buyer`,
    TRIM(bronce.`external_buyer_document`) AS `external_buyer_document`,
    TRY_CAST(NULLIF(TRIM(bronce.`voucher_origin_type_id`), '') AS SMALLINT) AS `voucher_origin_type_id`,
    struct(bronce.`id`, bronce.`voucher_type_id`, bronce.`cash_register_id`, bronce.`cash_register_management_id`, bronce.`issue_date`, bronce.`affiliation_id`, bronce.`buyer_id`, bronce.`sub_total`, bronce.`tax`, bronce.`discount`, bronce.`total`, bronce.`original_total`, bronce.`payment_type_id`, bronce.`installment_count`, bronce.`payment_modality_type_id`, bronce.`fractionation_modality_type_id`, bronce.`product_plan_id`, bronce.`voucher_status_type_id`, bronce.`pharmacy_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`account_number`, bronce.`pay_by_external_buyer`, bronce.`voucher_origin_type_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.economia.payment_voucher AS bronce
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
    CASE WHEN NULLIF(TRIM(_original.`id`), '') IS NOT NULL AND `id` IS NULL THEN 'tipo_invalido:id' END,
    CASE WHEN NOT COALESCE(change_type IN ('UPSERT', 'DELETE'), false) THEN 'operacion_invalida' END
  ), motivo -> motivo IS NOT NULL), CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN NULLIF(TRIM(_original.`voucher_type_id`), '') IS NOT NULL AND `voucher_type_id` IS NULL THEN 'tipo_invalido:voucher_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`cash_register_id`), '') IS NOT NULL AND `cash_register_id` IS NULL THEN 'tipo_invalido:cash_register_id' END,
    CASE WHEN NULLIF(TRIM(_original.`cash_register_management_id`), '') IS NOT NULL AND `cash_register_management_id` IS NULL THEN 'tipo_invalido:cash_register_management_id' END,
    CASE WHEN NULLIF(TRIM(_original.`issue_date`), '') IS NOT NULL AND `issue_date` IS NULL THEN 'tipo_invalido:issue_date' END,
    CASE WHEN NULLIF(TRIM(_original.`affiliation_id`), '') IS NOT NULL AND `affiliation_id` IS NULL THEN 'tipo_invalido:affiliation_id' END,
    CASE WHEN NULLIF(TRIM(_original.`buyer_id`), '') IS NOT NULL AND `buyer_id` IS NULL THEN 'tipo_invalido:buyer_id' END,
    CASE WHEN (NULLIF(TRIM(_original.`sub_total`), '') IS NOT NULL AND `sub_total` IS NULL) OR length(regexp_extract(TRIM(_original.`sub_total`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:sub_total' END,
    CASE WHEN (NULLIF(TRIM(_original.`tax`), '') IS NOT NULL AND `tax` IS NULL) OR length(regexp_extract(TRIM(_original.`tax`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:tax' END,
    CASE WHEN (NULLIF(TRIM(_original.`discount`), '') IS NOT NULL AND `discount` IS NULL) OR length(regexp_extract(TRIM(_original.`discount`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:discount' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:total' END,
    CASE WHEN `discount_user_id` IS NOT NULL AND NOT (lower(`discount_user_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:discount_user_id' END,
    CASE WHEN (NULLIF(TRIM(_original.`original_total`), '') IS NOT NULL AND `original_total` IS NULL) OR length(regexp_extract(TRIM(_original.`original_total`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:original_total' END,
    CASE WHEN NULLIF(TRIM(_original.`payment_type_id`), '') IS NOT NULL AND `payment_type_id` IS NULL THEN 'tipo_invalido:payment_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`installment_count`), '') IS NOT NULL AND `installment_count` IS NULL THEN 'tipo_invalido:installment_count' END,
    CASE WHEN NULLIF(TRIM(_original.`payment_modality_type_id`), '') IS NOT NULL AND `payment_modality_type_id` IS NULL THEN 'tipo_invalido:payment_modality_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`fractionation_modality_type_id`), '') IS NOT NULL AND `fractionation_modality_type_id` IS NULL THEN 'tipo_invalido:fractionation_modality_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_plan_id`), '') IS NOT NULL AND `product_plan_id` IS NULL THEN 'tipo_invalido:product_plan_id' END,
    CASE WHEN NULLIF(TRIM(_original.`voucher_status_type_id`), '') IS NOT NULL AND `voucher_status_type_id` IS NULL THEN 'tipo_invalido:voucher_status_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`pharmacy_id`), '') IS NOT NULL AND `pharmacy_id` IS NULL THEN 'tipo_invalido:pharmacy_id' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NULLIF(TRIM(_original.`account_number`), '') IS NOT NULL AND `account_number` IS NULL THEN 'tipo_invalido:account_number' END,
    CASE WHEN NULLIF(TRIM(_original.`pay_by_external_buyer`), '') IS NOT NULL AND `pay_by_external_buyer` IS NULL THEN 'tipo_invalido:pay_by_external_buyer' END,
    CASE WHEN `voucher_origin_type_id` IS NULL THEN 'campo_requerido:voucher_origin_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`voucher_origin_type_id`), '') IS NOT NULL AND `voucher_origin_type_id` IS NULL THEN 'tipo_invalido:voucher_origin_type_id' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW economia_payment_voucher_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_payment_voucher_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['payment_voucher'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['payment_voucher'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_payment_voucher_detail_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_voucher_id`), '') AS INT) AS `payment_voucher_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`service_catalog_id`), '') AS INT) AS `service_catalog_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`quantity`), '') AS INT) AS `quantity`,
    TRY_CAST(NULLIF(TRIM(bronce.`unit_price`), '') AS DECIMAL(10,2)) AS `unit_price`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(10,2)) AS `total`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`payment_voucher_id`, bronce.`service_catalog_id`, bronce.`quantity`, bronce.`unit_price`, bronce.`total`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.economia.payment_voucher_detail AS bronce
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
    CASE WHEN NULLIF(TRIM(_original.`id`), '') IS NOT NULL AND `id` IS NULL THEN 'tipo_invalido:id' END,
    CASE WHEN NOT COALESCE(change_type IN ('UPSERT', 'DELETE'), false) THEN 'operacion_invalida' END
  ), motivo -> motivo IS NOT NULL), CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN `payment_voucher_id` IS NULL THEN 'campo_requerido:payment_voucher_id' END,
    CASE WHEN NULLIF(TRIM(_original.`payment_voucher_id`), '') IS NOT NULL AND `payment_voucher_id` IS NULL THEN 'tipo_invalido:payment_voucher_id' END,
    CASE WHEN `service_catalog_id` IS NULL THEN 'campo_requerido:service_catalog_id' END,
    CASE WHEN NULLIF(TRIM(_original.`service_catalog_id`), '') IS NOT NULL AND `service_catalog_id` IS NULL THEN 'tipo_invalido:service_catalog_id' END,
    CASE WHEN `quantity` IS NULL THEN 'campo_requerido:quantity' END,
    CASE WHEN NULLIF(TRIM(_original.`quantity`), '') IS NOT NULL AND `quantity` IS NULL THEN 'tipo_invalido:quantity' END,
    CASE WHEN `unit_price` IS NULL THEN 'campo_requerido:unit_price' END,
    CASE WHEN (NULLIF(TRIM(_original.`unit_price`), '') IS NOT NULL AND `unit_price` IS NULL) OR length(regexp_extract(TRIM(_original.`unit_price`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:unit_price' END,
    CASE WHEN `total` IS NULL THEN 'campo_requerido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:total' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW economia_payment_voucher_detail_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_payment_voucher_detail_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['payment_voucher_detail'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['payment_voucher_detail'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_payment_voucher_payment_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_voucher_id`), '') AS INT) AS `payment_voucher_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`installment_id`), '') AS INT) AS `installment_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_type_id`), '') AS INT) AS `payment_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`amount`), '') AS DECIMAL(22,6)) AS `amount`,
    TRIM(bronce.`transaction_number`) AS `transaction_number`,
    TRY_CAST(NULLIF(TRIM(bronce.`item`), '') AS SMALLINT) AS `item`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`payment_voucher_id`, bronce.`installment_id`, bronce.`payment_type_id`, bronce.`amount`, bronce.`item`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.economia.payment_voucher_payment AS bronce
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
    CASE WHEN NULLIF(TRIM(_original.`id`), '') IS NOT NULL AND `id` IS NULL THEN 'tipo_invalido:id' END,
    CASE WHEN NOT COALESCE(change_type IN ('UPSERT', 'DELETE'), false) THEN 'operacion_invalida' END
  ), motivo -> motivo IS NOT NULL), CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN `payment_voucher_id` IS NULL THEN 'campo_requerido:payment_voucher_id' END,
    CASE WHEN NULLIF(TRIM(_original.`payment_voucher_id`), '') IS NOT NULL AND `payment_voucher_id` IS NULL THEN 'tipo_invalido:payment_voucher_id' END,
    CASE WHEN NULLIF(TRIM(_original.`installment_id`), '') IS NOT NULL AND `installment_id` IS NULL THEN 'tipo_invalido:installment_id' END,
    CASE WHEN `payment_type_id` IS NULL THEN 'campo_requerido:payment_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`payment_type_id`), '') IS NOT NULL AND `payment_type_id` IS NULL THEN 'tipo_invalido:payment_type_id' END,
    CASE WHEN `amount` IS NULL THEN 'campo_requerido:amount' END,
    CASE WHEN (NULLIF(TRIM(_original.`amount`), '') IS NOT NULL AND `amount` IS NULL) OR length(regexp_extract(TRIM(_original.`amount`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:amount' END,
    CASE WHEN `item` IS NULL THEN 'campo_requerido:item' END,
    CASE WHEN NULLIF(TRIM(_original.`item`), '') IS NOT NULL AND `item` IS NULL THEN 'tipo_invalido:item' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW economia_payment_voucher_payment_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_payment_voucher_payment_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['payment_voucher_payment'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['payment_voucher_payment'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_payment_plan_installments_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_voucher_id`), '') AS INT) AS `payment_voucher_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`installment_number`), '') AS INT) AS `installment_number`,
    TRY_CAST(NULLIF(TRIM(bronce.`installment_amount`), '') AS DECIMAL(10,2)) AS `installment_amount`,
    TRY_CAST(NULLIF(TRIM(bronce.`due_date`), '') AS DATE) AS `due_date`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_date`), '') AS DATE) AS `payment_date`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_status_type_id`), '') AS INT) AS `payment_status_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_type_id`), '') AS INT) AS `payment_type_id`,
    TRIM(bronce.`observations`) AS `observations`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRIM(bronce.`serie_number`) AS `serie_number`,
    TRIM(bronce.`voucher_number`) AS `voucher_number`,
    TRIM(bronce.`voucher_code`) AS `voucher_code`,
    TRY_CAST(NULLIF(TRIM(bronce.`cash_register_id`), '') AS INT) AS `cash_register_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`cash_register_management_id`), '') AS INT) AS `cash_register_management_id`,
    struct(bronce.`id`, bronce.`payment_voucher_id`, bronce.`installment_number`, bronce.`installment_amount`, bronce.`due_date`, bronce.`payment_date`, bronce.`payment_status_type_id`, bronce.`payment_type_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`cash_register_id`, bronce.`cash_register_management_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.economia.payment_plan_installments AS bronce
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
    CASE WHEN NULLIF(TRIM(_original.`id`), '') IS NOT NULL AND `id` IS NULL THEN 'tipo_invalido:id' END,
    CASE WHEN NOT COALESCE(change_type IN ('UPSERT', 'DELETE'), false) THEN 'operacion_invalida' END
  ), motivo -> motivo IS NOT NULL), CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN NULLIF(TRIM(_original.`payment_voucher_id`), '') IS NOT NULL AND `payment_voucher_id` IS NULL THEN 'tipo_invalido:payment_voucher_id' END,
    CASE WHEN NULLIF(TRIM(_original.`installment_number`), '') IS NOT NULL AND `installment_number` IS NULL THEN 'tipo_invalido:installment_number' END,
    CASE WHEN (NULLIF(TRIM(_original.`installment_amount`), '') IS NOT NULL AND `installment_amount` IS NULL) OR length(regexp_extract(TRIM(_original.`installment_amount`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:installment_amount' END,
    CASE WHEN NULLIF(TRIM(_original.`due_date`), '') IS NOT NULL AND `due_date` IS NULL THEN 'tipo_invalido:due_date' END,
    CASE WHEN NULLIF(TRIM(_original.`payment_date`), '') IS NOT NULL AND `payment_date` IS NULL THEN 'tipo_invalido:payment_date' END,
    CASE WHEN NULLIF(TRIM(_original.`payment_status_type_id`), '') IS NOT NULL AND `payment_status_type_id` IS NULL THEN 'tipo_invalido:payment_status_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`payment_type_id`), '') IS NOT NULL AND `payment_type_id` IS NULL THEN 'tipo_invalido:payment_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NULLIF(TRIM(_original.`cash_register_id`), '') IS NOT NULL AND `cash_register_id` IS NULL THEN 'tipo_invalido:cash_register_id' END,
    CASE WHEN NULLIF(TRIM(_original.`cash_register_management_id`), '') IS NOT NULL AND `cash_register_management_id` IS NULL THEN 'tipo_invalido:cash_register_management_id' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN NOT COALESCE((installment_amount IS NULL OR installment_amount >= 0), false) THEN 'importe_cuota_negativo' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW economia_payment_plan_installments_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_payment_plan_installments_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['payment_plan_installments'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['payment_plan_installments'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_payment_voucher_cancellation_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_voucher_id`), '') AS INT) AS `payment_voucher_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_past_date`), '') AS BOOLEAN) AS `is_past_date`,
    NULLIF(TRIM(bronce.`authorized_by`), '') AS `authorized_by`,
    TRIM(bronce.`reason`) AS `reason`,
    TRY_CAST(NULLIF(TRIM(bronce.`products_returned`), '') AS BOOLEAN) AS `products_returned`,
    TRY_CAST(NULLIF(TRIM(bronce.`cancelled_at`), '') AS TIMESTAMP) AS `cancelled_at`,
    NULLIF(TRIM(bronce.`cancelled_by`), '') AS `cancelled_by`,
    struct(bronce.`id`, bronce.`payment_voucher_id`, bronce.`is_past_date`, bronce.`products_returned`, bronce.`cancelled_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.economia.payment_voucher_cancellation AS bronce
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
    CASE WHEN `payment_voucher_id` IS NULL THEN 'campo_requerido:payment_voucher_id' END,
    CASE WHEN NULLIF(TRIM(_original.`payment_voucher_id`), '') IS NOT NULL AND `payment_voucher_id` IS NULL THEN 'tipo_invalido:payment_voucher_id' END,
    CASE WHEN `is_past_date` IS NULL THEN 'campo_requerido:is_past_date' END,
    CASE WHEN NULLIF(TRIM(_original.`is_past_date`), '') IS NOT NULL AND `is_past_date` IS NULL THEN 'tipo_invalido:is_past_date' END,
    CASE WHEN `authorized_by` IS NOT NULL AND NOT (lower(`authorized_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:authorized_by' END,
    CASE WHEN NULLIF(TRIM(_original.`products_returned`), '') IS NOT NULL AND `products_returned` IS NULL THEN 'tipo_invalido:products_returned' END,
    CASE WHEN `cancelled_at` IS NULL THEN 'campo_requerido:cancelled_at' END,
    CASE WHEN NULLIF(TRIM(_original.`cancelled_at`), '') IS NOT NULL AND `cancelled_at` IS NULL THEN 'tipo_invalido:cancelled_at' END,
    CASE WHEN `cancelled_by` IS NOT NULL AND NOT (lower(`cancelled_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:cancelled_by' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW economia_payment_voucher_cancellation_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_payment_voucher_cancellation_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['payment_voucher_cancellation'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['payment_voucher_cancellation'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_payment_type_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRIM(bronce.`icon`) AS `icon`,
    struct(bronce.`id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.economia.payment_type AS bronce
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

CREATE TEMPORARY VIEW economia_payment_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_payment_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['payment_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['payment_type'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_payment_status_type_calidad AS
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
  FROM bronze.economia.payment_status_type AS bronce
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

CREATE TEMPORARY VIEW economia_payment_status_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_payment_status_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['payment_status_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['payment_status_type'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_voucher_status_type_calidad AS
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
  FROM bronze.economia.voucher_status_type AS bronce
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

CREATE TEMPORARY VIEW economia_voucher_status_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_voucher_status_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['voucher_status_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['voucher_status_type'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_voucher_type_calidad AS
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
  FROM bronze.economia.voucher_type AS bronce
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

CREATE TEMPORARY VIEW economia_voucher_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_voucher_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['voucher_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['voucher_type'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW economia_credit_note_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`voucher_type_id`), '') AS INT) AS `voucher_type_id`,
    TRIM(bronce.`serie_number`) AS `serie_number`,
    TRIM(bronce.`credit_note_number`) AS `credit_note_number`,
    TRIM(bronce.`credit_note_code`) AS `credit_note_code`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_voucher_id`), '') AS INT) AS `payment_voucher_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`partial_return_id`), '') AS INT) AS `partial_return_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`cash_register_id`), '') AS INT) AS `cash_register_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`cash_register_management_id`), '') AS INT) AS `cash_register_management_id`,
    TRIM(bronce.`reason_code`) AS `reason_code`,
    TRY_CAST(NULLIF(TRIM(bronce.`sub_total`), '') AS DECIMAL(22,6)) AS `sub_total`,
    TRY_CAST(NULLIF(TRIM(bronce.`discount`), '') AS DECIMAL(22,6)) AS `discount`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(22,6)) AS `total`,
    TRY_CAST(NULLIF(TRIM(bronce.`rounding`), '') AS DECIMAL(22,6)) AS `rounding`,
    TRY_CAST(NULLIF(TRIM(bronce.`delivered_amount`), '') AS DECIMAL(22,6)) AS `delivered_amount`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_type_id`), '') AS INT) AS `payment_type_id`,
    TRIM(bronce.`transaction_number`) AS `transaction_number`,
    NULLIF(TRIM(bronce.`authorized_by`), '') AS `authorized_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`voucher_type_id`, bronce.`payment_voucher_id`, bronce.`partial_return_id`, bronce.`cash_register_id`, bronce.`cash_register_management_id`, bronce.`sub_total`, bronce.`discount`, bronce.`total`, bronce.`rounding`, bronce.`delivered_amount`, bronce.`payment_type_id`, bronce.`is_active`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.economia.credit_note AS bronce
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
    CASE WHEN NULLIF(TRIM(_original.`id`), '') IS NOT NULL AND `id` IS NULL THEN 'tipo_invalido:id' END,
    CASE WHEN NOT COALESCE(change_type IN ('UPSERT', 'DELETE'), false) THEN 'operacion_invalida' END
  ), motivo -> motivo IS NOT NULL), CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN NULLIF(TRIM(_original.`voucher_type_id`), '') IS NOT NULL AND `voucher_type_id` IS NULL THEN 'tipo_invalido:voucher_type_id' END,
    CASE WHEN `payment_voucher_id` IS NULL THEN 'campo_requerido:payment_voucher_id' END,
    CASE WHEN NULLIF(TRIM(_original.`payment_voucher_id`), '') IS NOT NULL AND `payment_voucher_id` IS NULL THEN 'tipo_invalido:payment_voucher_id' END,
    CASE WHEN NULLIF(TRIM(_original.`partial_return_id`), '') IS NOT NULL AND `partial_return_id` IS NULL THEN 'tipo_invalido:partial_return_id' END,
    CASE WHEN NULLIF(TRIM(_original.`cash_register_id`), '') IS NOT NULL AND `cash_register_id` IS NULL THEN 'tipo_invalido:cash_register_id' END,
    CASE WHEN NULLIF(TRIM(_original.`cash_register_management_id`), '') IS NOT NULL AND `cash_register_management_id` IS NULL THEN 'tipo_invalido:cash_register_management_id' END,
    CASE WHEN (NULLIF(TRIM(_original.`sub_total`), '') IS NOT NULL AND `sub_total` IS NULL) OR length(regexp_extract(TRIM(_original.`sub_total`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:sub_total' END,
    CASE WHEN (NULLIF(TRIM(_original.`discount`), '') IS NOT NULL AND `discount` IS NULL) OR length(regexp_extract(TRIM(_original.`discount`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:discount' END,
    CASE WHEN `total` IS NULL THEN 'campo_requerido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`rounding`), '') IS NOT NULL AND `rounding` IS NULL) OR length(regexp_extract(TRIM(_original.`rounding`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:rounding' END,
    CASE WHEN `delivered_amount` IS NULL THEN 'campo_requerido:delivered_amount' END,
    CASE WHEN (NULLIF(TRIM(_original.`delivered_amount`), '') IS NOT NULL AND `delivered_amount` IS NULL) OR length(regexp_extract(TRIM(_original.`delivered_amount`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:delivered_amount' END,
    CASE WHEN `payment_type_id` IS NULL THEN 'campo_requerido:payment_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`payment_type_id`), '') IS NOT NULL AND `payment_type_id` IS NULL THEN 'tipo_invalido:payment_type_id' END,
    CASE WHEN `authorized_by` IS NOT NULL AND NOT (lower(`authorized_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:authorized_by' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW economia_credit_note_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM economia_credit_note_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['credit_note'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['credit_note'].rows AS completo
FROM economia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);
