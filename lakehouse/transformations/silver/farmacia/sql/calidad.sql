-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE TEMPORARY VIEW farmacia_pharmacy_product_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`code`) AS `code`,
    TRIM(bronce.`commercial_code`) AS `commercial_code`,
    TRIM(bronce.`name`) AS `name`,
    TRIM(bronce.`commercial_name`) AS `commercial_name`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_type_id`), '') AS INT) AS `product_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`purchase_price`), '') AS DECIMAL(22,6)) AS `purchase_price`,
    TRY_CAST(NULLIF(TRIM(bronce.`minimum_stock`), '') AS INT) AS `minimum_stock`,
    TRIM(bronce.`denomination`) AS `denomination`,
    TRIM(bronce.`concentration`) AS `concentration`,
    TRIM(bronce.`presentation`) AS `presentation`,
    TRIM(bronce.`pharmaceutical_form`) AS `pharmaceutical_form`,
    TRY_CAST(NULLIF(TRIM(bronce.`cost_center_id`), '') AS INT) AS `cost_center_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`budget_item_id`), '') AS INT) AS `budget_item_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`product_type_id`, bronce.`purchase_price`, bronce.`minimum_stock`, bronce.`cost_center_id`, bronce.`budget_item_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.farmacia.pharmacy_product AS bronce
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
    CASE WHEN `product_type_id` IS NULL THEN 'campo_requerido:product_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_type_id`), '') IS NOT NULL AND `product_type_id` IS NULL THEN 'tipo_invalido:product_type_id' END,
    CASE WHEN (NULLIF(TRIM(_original.`purchase_price`), '') IS NOT NULL AND `purchase_price` IS NULL) OR length(regexp_extract(TRIM(_original.`purchase_price`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:purchase_price' END,
    CASE WHEN NULLIF(TRIM(_original.`minimum_stock`), '') IS NOT NULL AND `minimum_stock` IS NULL THEN 'tipo_invalido:minimum_stock' END,
    CASE WHEN NULLIF(TRIM(_original.`cost_center_id`), '') IS NOT NULL AND `cost_center_id` IS NULL THEN 'tipo_invalido:cost_center_id' END,
    CASE WHEN NULLIF(TRIM(_original.`budget_item_id`), '') IS NOT NULL AND `budget_item_id` IS NULL THEN 'tipo_invalido:budget_item_id' END,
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

CREATE TEMPORARY VIEW farmacia_pharmacy_product_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_product_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_product'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_product'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_product_plan_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_id`), '') AS INT) AS `product_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_plan_id`), '') AS INT) AS `product_plan_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`unit_price`), '') AS DECIMAL(22,6)) AS `unit_price`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`product_id`, bronce.`product_plan_id`, bronce.`unit_price`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.farmacia.pharmacy_product_plan AS bronce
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
    CASE WHEN `product_id` IS NULL THEN 'campo_requerido:product_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_id`), '') IS NOT NULL AND `product_id` IS NULL THEN 'tipo_invalido:product_id' END,
    CASE WHEN `product_plan_id` IS NULL THEN 'campo_requerido:product_plan_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_plan_id`), '') IS NOT NULL AND `product_plan_id` IS NULL THEN 'tipo_invalido:product_plan_id' END,
    CASE WHEN `unit_price` IS NULL THEN 'campo_requerido:unit_price' END,
    CASE WHEN (NULLIF(TRIM(_original.`unit_price`), '') IS NOT NULL AND `unit_price` IS NULL) OR length(regexp_extract(TRIM(_original.`unit_price`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:unit_price' END,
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

CREATE TEMPORARY VIEW farmacia_pharmacy_product_plan_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_product_plan_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_product_plan'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_product_plan'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_product_type_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`product_type_id`), '') AS INT) AS `product_type_id`,
    TRIM(bronce.`product_type_name`) AS `product_type_name`,
    struct(bronce.`product_type_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.farmacia.pharmacy_product_type AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `product_type_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `product_type_id` IS NULL THEN 'clave_requerida:product_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_type_id`), '') IS NOT NULL AND `product_type_id` IS NULL THEN 'tipo_invalido:product_type_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `product_type_name` IS NULL THEN 'campo_requerido:product_type_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_product_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_product_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_product_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_product_type'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`local_type_id`), '') AS INT) AS `local_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`branch_id`), '') AS INT) AS `branch_id`,
    struct(bronce.`id`, bronce.`local_type_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`branch_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.farmacia.pharmacy_warehouse AS bronce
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
    CASE WHEN `local_type_id` IS NULL THEN 'campo_requerido:local_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`local_type_id`), '') IS NOT NULL AND `local_type_id` IS NULL THEN 'tipo_invalido:local_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NULLIF(TRIM(_original.`branch_id`), '') IS NOT NULL AND `branch_id` IS NULL THEN 'tipo_invalido:branch_id' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_warehouse_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_warehouse'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_warehouse'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_movement_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`movement_number`) AS `movement_number`,
    TRIM(bronce.`movement_type`) AS `movement_type`,
    TRY_CAST(NULLIF(TRIM(bronce.`origin_id`), '') AS INT) AS `origin_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`destination_id`), '') AS INT) AS `destination_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`concept_type_id`), '') AS INT) AS `concept_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`document_type_id`), '') AS INT) AS `document_type_id`,
    TRIM(bronce.`document_number`) AS `document_number`,
    TRY_CAST(NULLIF(TRIM(bronce.`purchase_type_id`), '') AS INT) AS `purchase_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`origin_document_type_id`), '') AS INT) AS `origin_document_type_id`,
    TRIM(bronce.`origin_document_number`) AS `origin_document_number`,
    TRY_CAST(NULLIF(TRIM(bronce.`process_type_id`), '') AS INT) AS `process_type_id`,
    TRIM(bronce.`process_number`) AS `process_number`,
    TRIM(bronce.`ruc`) AS `ruc`,
    TRIM(bronce.`business_name`) AS `business_name`,
    TRIM(bronce.`address`) AS `address`,
    TRIM(bronce.`observations`) AS `observations`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_warehouse`), '') AS BOOLEAN) AS `is_warehouse`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(22,6)) AS `total`,
    TRY_CAST(NULLIF(TRIM(bronce.`reference_movement_id`), '') AS INT) AS `reference_movement_id`,
    struct(bronce.`id`, bronce.`origin_id`, bronce.`destination_id`, bronce.`concept_type_id`, bronce.`document_type_id`, bronce.`purchase_type_id`, bronce.`origin_document_type_id`, bronce.`process_type_id`, bronce.`is_warehouse`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`total`, bronce.`reference_movement_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.farmacia.pharmacy_warehouse_movement AS bronce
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
    CASE WHEN `movement_number` IS NULL THEN 'campo_requerido:movement_number' END,
    CASE WHEN `movement_type` IS NULL THEN 'campo_requerido:movement_type' END,
    CASE WHEN NULLIF(TRIM(_original.`origin_id`), '') IS NOT NULL AND `origin_id` IS NULL THEN 'tipo_invalido:origin_id' END,
    CASE WHEN `destination_id` IS NULL THEN 'campo_requerido:destination_id' END,
    CASE WHEN NULLIF(TRIM(_original.`destination_id`), '') IS NOT NULL AND `destination_id` IS NULL THEN 'tipo_invalido:destination_id' END,
    CASE WHEN `concept_type_id` IS NULL THEN 'campo_requerido:concept_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`concept_type_id`), '') IS NOT NULL AND `concept_type_id` IS NULL THEN 'tipo_invalido:concept_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`document_type_id`), '') IS NOT NULL AND `document_type_id` IS NULL THEN 'tipo_invalido:document_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`purchase_type_id`), '') IS NOT NULL AND `purchase_type_id` IS NULL THEN 'tipo_invalido:purchase_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`origin_document_type_id`), '') IS NOT NULL AND `origin_document_type_id` IS NULL THEN 'tipo_invalido:origin_document_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`process_type_id`), '') IS NOT NULL AND `process_type_id` IS NULL THEN 'tipo_invalido:process_type_id' END,
    CASE WHEN `is_warehouse` IS NULL THEN 'campo_requerido:is_warehouse' END,
    CASE WHEN NULLIF(TRIM(_original.`is_warehouse`), '') IS NOT NULL AND `is_warehouse` IS NULL THEN 'tipo_invalido:is_warehouse' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN `total` IS NULL THEN 'campo_requerido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:total' END,
    CASE WHEN NULLIF(TRIM(_original.`reference_movement_id`), '') IS NOT NULL AND `reference_movement_id` IS NULL THEN 'tipo_invalido:reference_movement_id' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_movement_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_warehouse_movement_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_warehouse_movement'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_warehouse_movement'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_movement_detail_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`movement_id`), '') AS INT) AS `movement_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`pharmacy_product_id`), '') AS INT) AS `pharmacy_product_id`,
    TRIM(bronce.`code`) AS `code`,
    TRIM(bronce.`commercial_code`) AS `commercial_code`,
    TRY_CAST(NULLIF(TRIM(bronce.`quantity`), '') AS INT) AS `quantity`,
    TRY_CAST(NULLIF(TRIM(bronce.`price`), '') AS DECIMAL(22,6)) AS `price`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(22,6)) AS `total`,
    TRY_CAST(NULLIF(TRIM(bronce.`expiration_date`), '') AS DATE) AS `expiration_date`,
    TRIM(bronce.`lot`) AS `lot`,
    TRIM(bronce.`sanitary_registry`) AS `sanitary_registry`,
    TRIM(bronce.`presentation`) AS `presentation`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`movement_id`, bronce.`pharmacy_product_id`, bronce.`quantity`, bronce.`price`, bronce.`total`, bronce.`expiration_date`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.farmacia.pharmacy_warehouse_movement_detail AS bronce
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
    CASE WHEN `movement_id` IS NULL THEN 'campo_requerido:movement_id' END,
    CASE WHEN NULLIF(TRIM(_original.`movement_id`), '') IS NOT NULL AND `movement_id` IS NULL THEN 'tipo_invalido:movement_id' END,
    CASE WHEN `pharmacy_product_id` IS NULL THEN 'campo_requerido:pharmacy_product_id' END,
    CASE WHEN NULLIF(TRIM(_original.`pharmacy_product_id`), '') IS NOT NULL AND `pharmacy_product_id` IS NULL THEN 'tipo_invalido:pharmacy_product_id' END,
    CASE WHEN `code` IS NULL THEN 'campo_requerido:code' END,
    CASE WHEN `quantity` IS NULL THEN 'campo_requerido:quantity' END,
    CASE WHEN NULLIF(TRIM(_original.`quantity`), '') IS NOT NULL AND `quantity` IS NULL THEN 'tipo_invalido:quantity' END,
    CASE WHEN `price` IS NULL THEN 'campo_requerido:price' END,
    CASE WHEN (NULLIF(TRIM(_original.`price`), '') IS NOT NULL AND `price` IS NULL) OR length(regexp_extract(TRIM(_original.`price`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:price' END,
    CASE WHEN `total` IS NULL THEN 'campo_requerido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:total' END,
    CASE WHEN `expiration_date` IS NULL THEN 'campo_requerido:expiration_date' END,
    CASE WHEN NULLIF(TRIM(_original.`expiration_date`), '') IS NOT NULL AND `expiration_date` IS NULL THEN 'tipo_invalido:expiration_date' END,
    CASE WHEN `lot` IS NULL THEN 'campo_requerido:lot' END,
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

CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_movement_detail_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_warehouse_movement_detail_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_warehouse_movement_detail'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_warehouse_movement_detail'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_stock_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`pharmacy_warehouse_id`), '') AS INT) AS `pharmacy_warehouse_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_id`), '') AS INT) AS `product_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`quantity`), '') AS INT) AS `quantity`,
    TRY_CAST(NULLIF(TRIM(bronce.`price`), '') AS DECIMAL(22,6)) AS `price`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    struct(bronce.`id`, bronce.`pharmacy_warehouse_id`, bronce.`product_id`, bronce.`quantity`, bronce.`price`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.farmacia.pharmacy_warehouse_stock AS bronce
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
    CASE WHEN `pharmacy_warehouse_id` IS NULL THEN 'campo_requerido:pharmacy_warehouse_id' END,
    CASE WHEN NULLIF(TRIM(_original.`pharmacy_warehouse_id`), '') IS NOT NULL AND `pharmacy_warehouse_id` IS NULL THEN 'tipo_invalido:pharmacy_warehouse_id' END,
    CASE WHEN `product_id` IS NULL THEN 'campo_requerido:product_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_id`), '') IS NOT NULL AND `product_id` IS NULL THEN 'tipo_invalido:product_id' END,
    CASE WHEN `quantity` IS NULL THEN 'campo_requerido:quantity' END,
    CASE WHEN NULLIF(TRIM(_original.`quantity`), '') IS NOT NULL AND `quantity` IS NULL THEN 'tipo_invalido:quantity' END,
    CASE WHEN `price` IS NULL THEN 'campo_requerido:price' END,
    CASE WHEN (NULLIF(TRIM(_original.`price`), '') IS NOT NULL AND `price` IS NULL) OR length(regexp_extract(TRIM(_original.`price`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:price' END,
    CASE WHEN `updated_at` IS NULL THEN 'campo_requerido:updated_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN NOT COALESCE((quantity IS NULL OR quantity >= 0), false) THEN 'stock_negativo' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_stock_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_warehouse_stock_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_warehouse_stock'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_warehouse_stock'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_stock_detail_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`pharmacy_warehouse_id`), '') AS INT) AS `pharmacy_warehouse_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_id`), '') AS INT) AS `product_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`quantity`), '') AS INT) AS `quantity`,
    TRIM(bronce.`lot`) AS `lot`,
    TRY_CAST(NULLIF(TRIM(bronce.`expiration_date`), '') AS DATE) AS `expiration_date`,
    TRY_CAST(NULLIF(TRIM(bronce.`price`), '') AS DECIMAL(22,6)) AS `price`,
    TRIM(bronce.`sanitary_registry`) AS `sanitary_registry`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    struct(bronce.`id`, bronce.`pharmacy_warehouse_id`, bronce.`product_id`, bronce.`quantity`, bronce.`expiration_date`, bronce.`price`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.farmacia.pharmacy_warehouse_stock_detail AS bronce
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
    CASE WHEN `pharmacy_warehouse_id` IS NULL THEN 'campo_requerido:pharmacy_warehouse_id' END,
    CASE WHEN NULLIF(TRIM(_original.`pharmacy_warehouse_id`), '') IS NOT NULL AND `pharmacy_warehouse_id` IS NULL THEN 'tipo_invalido:pharmacy_warehouse_id' END,
    CASE WHEN `product_id` IS NULL THEN 'campo_requerido:product_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_id`), '') IS NOT NULL AND `product_id` IS NULL THEN 'tipo_invalido:product_id' END,
    CASE WHEN `quantity` IS NULL THEN 'campo_requerido:quantity' END,
    CASE WHEN NULLIF(TRIM(_original.`quantity`), '') IS NOT NULL AND `quantity` IS NULL THEN 'tipo_invalido:quantity' END,
    CASE WHEN `lot` IS NULL THEN 'campo_requerido:lot' END,
    CASE WHEN `expiration_date` IS NULL THEN 'campo_requerido:expiration_date' END,
    CASE WHEN NULLIF(TRIM(_original.`expiration_date`), '') IS NOT NULL AND `expiration_date` IS NULL THEN 'tipo_invalido:expiration_date' END,
    CASE WHEN `price` IS NULL THEN 'campo_requerido:price' END,
    CASE WHEN (NULLIF(TRIM(_original.`price`), '') IS NOT NULL AND `price` IS NULL) OR length(regexp_extract(TRIM(_original.`price`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:price' END,
    CASE WHEN `updated_at` IS NULL THEN 'campo_requerido:updated_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN NOT COALESCE((quantity IS NULL OR quantity >= 0), false) THEN 'stock_negativo' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_stock_detail_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_warehouse_stock_detail_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_warehouse_stock_detail'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_warehouse_stock_detail'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_concept_type_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`concept_type_id`), '') AS INT) AS `concept_type_id`,
    TRIM(bronce.`concept_type_name`) AS `concept_type_name`,
    struct(bronce.`concept_type_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.farmacia.pharmacy_warehouse_concept_type AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `concept_type_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `concept_type_id` IS NULL THEN 'clave_requerida:concept_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`concept_type_id`), '') IS NOT NULL AND `concept_type_id` IS NULL THEN 'tipo_invalido:concept_type_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `concept_type_name` IS NULL THEN 'campo_requerido:concept_type_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_concept_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_warehouse_concept_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_warehouse_concept_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_warehouse_concept_type'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_document_type_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`document_type_id`), '') AS INT) AS `document_type_id`,
    TRIM(bronce.`document_type_name`) AS `document_type_name`,
    struct(bronce.`document_type_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.farmacia.pharmacy_warehouse_document_type AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `document_type_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `document_type_id` IS NULL THEN 'clave_requerida:document_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`document_type_id`), '') IS NOT NULL AND `document_type_id` IS NULL THEN 'tipo_invalido:document_type_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `document_type_name` IS NULL THEN 'campo_requerido:document_type_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_warehouse_document_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_warehouse_document_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_warehouse_document_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_warehouse_document_type'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_pre_sale_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`pre_sale_code`) AS `pre_sale_code`,
    TRY_CAST(NULLIF(TRIM(bronce.`sale_type_id`), '') AS SMALLINT) AS `sale_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`prescription_type_id`), '') AS SMALLINT) AS `prescription_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`pre_sale_status_id`), '') AS SMALLINT) AS `pre_sale_status_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`pharmacy_id`), '') AS INT) AS `pharmacy_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`affiliation_id`), '') AS INT) AS `affiliation_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`account_number`), '') AS INT) AS `account_number`,
    TRIM(bronce.`external_full_name`) AS `external_full_name`,
    TRIM(bronce.`external_document`) AS `external_document`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_plan_id`), '') AS INT) AS `product_plan_id`,
    NULLIF(TRIM(bronce.`prescriber_id`), '') AS `prescriber_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`prescription_date`), '') AS DATE) AS `prescription_date`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(22,6)) AS `total`,
    TRY_CAST(NULLIF(TRIM(bronce.`reference_sale_id`), '') AS INT) AS `reference_sale_id`,
    TRIM(bronce.`observations`) AS `observations`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`frame_contract_id`), '') AS INT) AS `frame_contract_id`,
    struct(bronce.`id`, bronce.`sale_type_id`, bronce.`prescription_type_id`, bronce.`pre_sale_status_id`, bronce.`pharmacy_id`, bronce.`affiliation_id`, bronce.`account_number`, bronce.`product_plan_id`, bronce.`prescription_date`, bronce.`total`, bronce.`reference_sale_id`, bronce.`created_at`, bronce.`updated_at`, bronce.`frame_contract_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.farmacia.pharmacy_dispensation_pre_sale AS bronce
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
    CASE WHEN `pre_sale_code` IS NULL THEN 'campo_requerido:pre_sale_code' END,
    CASE WHEN `sale_type_id` IS NULL THEN 'campo_requerido:sale_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`sale_type_id`), '') IS NOT NULL AND `sale_type_id` IS NULL THEN 'tipo_invalido:sale_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`prescription_type_id`), '') IS NOT NULL AND `prescription_type_id` IS NULL THEN 'tipo_invalido:prescription_type_id' END,
    CASE WHEN `pre_sale_status_id` IS NULL THEN 'campo_requerido:pre_sale_status_id' END,
    CASE WHEN NULLIF(TRIM(_original.`pre_sale_status_id`), '') IS NOT NULL AND `pre_sale_status_id` IS NULL THEN 'tipo_invalido:pre_sale_status_id' END,
    CASE WHEN `pharmacy_id` IS NULL THEN 'campo_requerido:pharmacy_id' END,
    CASE WHEN NULLIF(TRIM(_original.`pharmacy_id`), '') IS NOT NULL AND `pharmacy_id` IS NULL THEN 'tipo_invalido:pharmacy_id' END,
    CASE WHEN NULLIF(TRIM(_original.`affiliation_id`), '') IS NOT NULL AND `affiliation_id` IS NULL THEN 'tipo_invalido:affiliation_id' END,
    CASE WHEN NULLIF(TRIM(_original.`account_number`), '') IS NOT NULL AND `account_number` IS NULL THEN 'tipo_invalido:account_number' END,
    CASE WHEN NULLIF(TRIM(_original.`product_plan_id`), '') IS NOT NULL AND `product_plan_id` IS NULL THEN 'tipo_invalido:product_plan_id' END,
    CASE WHEN `prescriber_id` IS NOT NULL AND NOT (lower(`prescriber_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:prescriber_id' END,
    CASE WHEN NULLIF(TRIM(_original.`prescription_date`), '') IS NOT NULL AND `prescription_date` IS NULL THEN 'tipo_invalido:prescription_date' END,
    CASE WHEN `total` IS NULL THEN 'campo_requerido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:total' END,
    CASE WHEN NULLIF(TRIM(_original.`reference_sale_id`), '') IS NOT NULL AND `reference_sale_id` IS NULL THEN 'tipo_invalido:reference_sale_id' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NULLIF(TRIM(_original.`frame_contract_id`), '') IS NOT NULL AND `frame_contract_id` IS NULL THEN 'tipo_invalido:frame_contract_id' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_pre_sale_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_dispensation_pre_sale_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_dispensation_pre_sale'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_dispensation_pre_sale'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_pre_sale_detail_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`pre_sale_id`), '') AS INT) AS `pre_sale_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`item`), '') AS SMALLINT) AS `item`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_id`), '') AS INT) AS `product_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`quantity`), '') AS INT) AS `quantity`,
    TRY_CAST(NULLIF(TRIM(bronce.`price`), '') AS DECIMAL(22,6)) AS `price`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(22,6)) AS `total`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`pre_sale_id`, bronce.`item`, bronce.`product_id`, bronce.`quantity`, bronce.`price`, bronce.`total`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.farmacia.pharmacy_dispensation_pre_sale_detail AS bronce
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
    CASE WHEN `pre_sale_id` IS NULL THEN 'campo_requerido:pre_sale_id' END,
    CASE WHEN NULLIF(TRIM(_original.`pre_sale_id`), '') IS NOT NULL AND `pre_sale_id` IS NULL THEN 'tipo_invalido:pre_sale_id' END,
    CASE WHEN `item` IS NULL THEN 'campo_requerido:item' END,
    CASE WHEN NULLIF(TRIM(_original.`item`), '') IS NOT NULL AND `item` IS NULL THEN 'tipo_invalido:item' END,
    CASE WHEN `product_id` IS NULL THEN 'campo_requerido:product_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_id`), '') IS NOT NULL AND `product_id` IS NULL THEN 'tipo_invalido:product_id' END,
    CASE WHEN `quantity` IS NULL THEN 'campo_requerido:quantity' END,
    CASE WHEN NULLIF(TRIM(_original.`quantity`), '') IS NOT NULL AND `quantity` IS NULL THEN 'tipo_invalido:quantity' END,
    CASE WHEN `price` IS NULL THEN 'campo_requerido:price' END,
    CASE WHEN (NULLIF(TRIM(_original.`price`), '') IS NOT NULL AND `price` IS NULL) OR length(regexp_extract(TRIM(_original.`price`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:price' END,
    CASE WHEN `total` IS NULL THEN 'campo_requerido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:total' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN NOT COALESCE((quantity IS NULL OR quantity > 0), false) THEN 'cantidad_preventa_no_positiva' END,
    CASE WHEN NOT COALESCE((quantity IS NULL OR price IS NULL OR total IS NULL OR ABS(total - ROUND(try_multiply(quantity, price), 6)) <= 0.000001), false) THEN 'importe_linea_preventa' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_pre_sale_detail_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_dispensation_pre_sale_detail_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_dispensation_pre_sale_detail'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_dispensation_pre_sale_detail'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_prescription_type_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS SMALLINT) AS `id`,
    TRIM(bronce.`name`) AS `name`,
    struct(bronce.`id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.farmacia.pharmacy_dispensation_prescription_type AS bronce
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
    CASE WHEN `name` IS NULL THEN 'campo_requerido:name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_prescription_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_dispensation_prescription_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_dispensation_prescription_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_dispensation_prescription_type'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_sale_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`sale_code`) AS `sale_code`,
    TRY_CAST(NULLIF(TRIM(bronce.`sale_type_id`), '') AS SMALLINT) AS `sale_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`prescription_type_id`), '') AS SMALLINT) AS `prescription_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`sale_status_id`), '') AS SMALLINT) AS `sale_status_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`pre_sale_id`), '') AS INT) AS `pre_sale_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`pharmacy_id`), '') AS INT) AS `pharmacy_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`affiliation_id`), '') AS INT) AS `affiliation_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`account_number`), '') AS INT) AS `account_number`,
    TRIM(bronce.`external_full_name`) AS `external_full_name`,
    TRIM(bronce.`external_document`) AS `external_document`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_plan_id`), '') AS INT) AS `product_plan_id`,
    NULLIF(TRIM(bronce.`prescriber_id`), '') AS `prescriber_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`prescription_date`), '') AS DATE) AS `prescription_date`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(22,6)) AS `total`,
    TRY_CAST(NULLIF(TRIM(bronce.`reference_movement_id`), '') AS INT) AS `reference_movement_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`reference_voucher_id`), '') AS INT) AS `reference_voucher_id`,
    TRIM(bronce.`observations`) AS `observations`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`sale_type_id`, bronce.`prescription_type_id`, bronce.`sale_status_id`, bronce.`pre_sale_id`, bronce.`pharmacy_id`, bronce.`affiliation_id`, bronce.`account_number`, bronce.`product_plan_id`, bronce.`prescription_date`, bronce.`total`, bronce.`reference_movement_id`, bronce.`reference_voucher_id`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.farmacia.pharmacy_dispensation_sale AS bronce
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
    CASE WHEN `sale_type_id` IS NULL THEN 'campo_requerido:sale_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`sale_type_id`), '') IS NOT NULL AND `sale_type_id` IS NULL THEN 'tipo_invalido:sale_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`prescription_type_id`), '') IS NOT NULL AND `prescription_type_id` IS NULL THEN 'tipo_invalido:prescription_type_id' END,
    CASE WHEN `sale_status_id` IS NULL THEN 'campo_requerido:sale_status_id' END,
    CASE WHEN NULLIF(TRIM(_original.`sale_status_id`), '') IS NOT NULL AND `sale_status_id` IS NULL THEN 'tipo_invalido:sale_status_id' END,
    CASE WHEN NULLIF(TRIM(_original.`pre_sale_id`), '') IS NOT NULL AND `pre_sale_id` IS NULL THEN 'tipo_invalido:pre_sale_id' END,
    CASE WHEN `pharmacy_id` IS NULL THEN 'campo_requerido:pharmacy_id' END,
    CASE WHEN NULLIF(TRIM(_original.`pharmacy_id`), '') IS NOT NULL AND `pharmacy_id` IS NULL THEN 'tipo_invalido:pharmacy_id' END,
    CASE WHEN NULLIF(TRIM(_original.`affiliation_id`), '') IS NOT NULL AND `affiliation_id` IS NULL THEN 'tipo_invalido:affiliation_id' END,
    CASE WHEN NULLIF(TRIM(_original.`account_number`), '') IS NOT NULL AND `account_number` IS NULL THEN 'tipo_invalido:account_number' END,
    CASE WHEN NULLIF(TRIM(_original.`product_plan_id`), '') IS NOT NULL AND `product_plan_id` IS NULL THEN 'tipo_invalido:product_plan_id' END,
    CASE WHEN `prescriber_id` IS NOT NULL AND NOT (lower(`prescriber_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:prescriber_id' END,
    CASE WHEN NULLIF(TRIM(_original.`prescription_date`), '') IS NOT NULL AND `prescription_date` IS NULL THEN 'tipo_invalido:prescription_date' END,
    CASE WHEN `total` IS NULL THEN 'campo_requerido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:total' END,
    CASE WHEN `reference_movement_id` IS NULL THEN 'campo_requerido:reference_movement_id' END,
    CASE WHEN NULLIF(TRIM(_original.`reference_movement_id`), '') IS NOT NULL AND `reference_movement_id` IS NULL THEN 'tipo_invalido:reference_movement_id' END,
    CASE WHEN NULLIF(TRIM(_original.`reference_voucher_id`), '') IS NOT NULL AND `reference_voucher_id` IS NULL THEN 'tipo_invalido:reference_voucher_id' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_sale_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_dispensation_sale_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_dispensation_sale'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_dispensation_sale'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_sale_detail_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`sale_id`), '') AS INT) AS `sale_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`item`), '') AS SMALLINT) AS `item`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_id`), '') AS INT) AS `product_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`quantity`), '') AS INT) AS `quantity`,
    TRY_CAST(NULLIF(TRIM(bronce.`price`), '') AS DECIMAL(22,6)) AS `price`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(22,6)) AS `total`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`sale_id`, bronce.`item`, bronce.`product_id`, bronce.`quantity`, bronce.`price`, bronce.`total`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.farmacia.pharmacy_dispensation_sale_detail AS bronce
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
    CASE WHEN `sale_id` IS NULL THEN 'campo_requerido:sale_id' END,
    CASE WHEN NULLIF(TRIM(_original.`sale_id`), '') IS NOT NULL AND `sale_id` IS NULL THEN 'tipo_invalido:sale_id' END,
    CASE WHEN `item` IS NULL THEN 'campo_requerido:item' END,
    CASE WHEN NULLIF(TRIM(_original.`item`), '') IS NOT NULL AND `item` IS NULL THEN 'tipo_invalido:item' END,
    CASE WHEN `product_id` IS NULL THEN 'campo_requerido:product_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_id`), '') IS NOT NULL AND `product_id` IS NULL THEN 'tipo_invalido:product_id' END,
    CASE WHEN `quantity` IS NULL THEN 'campo_requerido:quantity' END,
    CASE WHEN NULLIF(TRIM(_original.`quantity`), '') IS NOT NULL AND `quantity` IS NULL THEN 'tipo_invalido:quantity' END,
    CASE WHEN `price` IS NULL THEN 'campo_requerido:price' END,
    CASE WHEN (NULLIF(TRIM(_original.`price`), '') IS NOT NULL AND `price` IS NULL) OR length(regexp_extract(TRIM(_original.`price`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:price' END,
    CASE WHEN `total` IS NULL THEN 'campo_requerido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:total' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN NOT COALESCE((quantity IS NULL OR quantity > 0), false) THEN 'cantidad_venta_no_positiva' END,
    CASE WHEN NOT COALESCE((quantity IS NULL OR price IS NULL OR total IS NULL OR ABS(total - ROUND(try_multiply(quantity, price), 6)) <= 0.000001), false) THEN 'importe_linea_venta' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_sale_detail_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_dispensation_sale_detail_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_dispensation_sale_detail'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_dispensation_sale_detail'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_sale_status_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS SMALLINT) AS `id`,
    TRIM(bronce.`name`) AS `name`,
    struct(bronce.`id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.farmacia.pharmacy_dispensation_sale_status AS bronce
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
    CASE WHEN `name` IS NULL THEN 'campo_requerido:name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_sale_status_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_dispensation_sale_status_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_dispensation_sale_status'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_dispensation_sale_status'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_sale_type_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS SMALLINT) AS `id`,
    TRIM(bronce.`name`) AS `name`,
    struct(bronce.`id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.farmacia.pharmacy_dispensation_sale_type AS bronce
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
    CASE WHEN `name` IS NULL THEN 'campo_requerido:name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_pharmacy_dispensation_sale_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_pharmacy_dispensation_sale_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['pharmacy_dispensation_sale_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['pharmacy_dispensation_sale_type'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_frame_contract_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`branch_id`), '') AS INT) AS `branch_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`contract_number`), '') AS INT) AS `contract_number`,
    TRY_CAST(NULLIF(TRIM(bronce.`issue_date`), '') AS DATE) AS `issue_date`,
    TRY_CAST(NULLIF(TRIM(bronce.`affiliation_id`), '') AS INT) AS `affiliation_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`document_type_id`), '') AS INT) AS `document_type_id`,
    TRIM(bronce.`document_number`) AS `document_number`,
    TRIM(bronce.`patient_name`) AS `patient_name`,
    TRY_CAST(NULLIF(TRIM(bronce.`patient_age`), '') AS SMALLINT) AS `patient_age`,
    TRIM(bronce.`phone`) AS `phone`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_plan_id`), '') AS INT) AS `product_plan_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(10,2)) AS `total`,
    TRY_CAST(NULLIF(TRIM(bronce.`advance_payment`), '') AS DECIMAL(10,2)) AS `advance_payment`,
    TRIM(bronce.`height_type`) AS `height_type`,
    TRY_CAST(NULLIF(TRIM(bronce.`delivery_date`), '') AS DATE) AS `delivery_date`,
    NULLIF(TRIM(bronce.`delivery_time`), '') AS `delivery_time`,
    TRIM(bronce.`observations`) AS `observations`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`discount`), '') AS DECIMAL(10,2)) AS `discount`,
    NULLIF(TRIM(bronce.`discount_user_id`), '') AS `discount_user_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`balance`), '') AS DECIMAL(10,2)) AS `balance`,
    struct(bronce.`id`, bronce.`branch_id`, bronce.`contract_number`, bronce.`issue_date`, bronce.`affiliation_id`, bronce.`document_type_id`, bronce.`patient_age`, bronce.`product_plan_id`, bronce.`total`, bronce.`advance_payment`, bronce.`delivery_date`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`discount`, bronce.`balance`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.farmacia.frame_contract AS bronce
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
    CASE WHEN `branch_id` IS NULL THEN 'campo_requerido:branch_id' END,
    CASE WHEN NULLIF(TRIM(_original.`branch_id`), '') IS NOT NULL AND `branch_id` IS NULL THEN 'tipo_invalido:branch_id' END,
    CASE WHEN `contract_number` IS NULL THEN 'campo_requerido:contract_number' END,
    CASE WHEN NULLIF(TRIM(_original.`contract_number`), '') IS NOT NULL AND `contract_number` IS NULL THEN 'tipo_invalido:contract_number' END,
    CASE WHEN `issue_date` IS NULL THEN 'campo_requerido:issue_date' END,
    CASE WHEN NULLIF(TRIM(_original.`issue_date`), '') IS NOT NULL AND `issue_date` IS NULL THEN 'tipo_invalido:issue_date' END,
    CASE WHEN NULLIF(TRIM(_original.`affiliation_id`), '') IS NOT NULL AND `affiliation_id` IS NULL THEN 'tipo_invalido:affiliation_id' END,
    CASE WHEN `document_type_id` IS NULL THEN 'campo_requerido:document_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`document_type_id`), '') IS NOT NULL AND `document_type_id` IS NULL THEN 'tipo_invalido:document_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`patient_age`), '') IS NOT NULL AND `patient_age` IS NULL THEN 'tipo_invalido:patient_age' END,
    CASE WHEN `product_plan_id` IS NULL THEN 'campo_requerido:product_plan_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_plan_id`), '') IS NOT NULL AND `product_plan_id` IS NULL THEN 'tipo_invalido:product_plan_id' END,
    CASE WHEN `total` IS NULL THEN 'campo_requerido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:total' END,
    CASE WHEN `advance_payment` IS NULL THEN 'campo_requerido:advance_payment' END,
    CASE WHEN (NULLIF(TRIM(_original.`advance_payment`), '') IS NOT NULL AND `advance_payment` IS NULL) OR length(regexp_extract(TRIM(_original.`advance_payment`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:advance_payment' END,
    CASE WHEN `delivery_date` IS NULL THEN 'campo_requerido:delivery_date' END,
    CASE WHEN NULLIF(TRIM(_original.`delivery_date`), '') IS NOT NULL AND `delivery_date` IS NULL THEN 'tipo_invalido:delivery_date' END,
    CASE WHEN `delivery_time` IS NOT NULL AND NOT (`delivery_time` RLIKE '^(([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9]([.][0-9]{1,6})?)?|24:00(:00([.]0{1,6})?)?)$') THEN 'tipo_invalido:delivery_time' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN `discount` IS NULL THEN 'campo_requerido:discount' END,
    CASE WHEN (NULLIF(TRIM(_original.`discount`), '') IS NOT NULL AND `discount` IS NULL) OR length(regexp_extract(TRIM(_original.`discount`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:discount' END,
    CASE WHEN `discount_user_id` IS NOT NULL AND NOT (lower(`discount_user_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:discount_user_id' END,
    CASE WHEN (NULLIF(TRIM(_original.`balance`), '') IS NOT NULL AND `balance` IS NULL) OR length(regexp_extract(TRIM(_original.`balance`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:balance' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_frame_contract_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_frame_contract_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['frame_contract'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['frame_contract'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW farmacia_frame_contract_detail_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`frame_contract_id`), '') AS INT) AS `frame_contract_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`item`), '') AS SMALLINT) AS `item`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_id`), '') AS INT) AS `product_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`quantity`), '') AS INT) AS `quantity`,
    TRY_CAST(NULLIF(TRIM(bronce.`price`), '') AS DECIMAL(22,6)) AS `price`,
    TRY_CAST(NULLIF(TRIM(bronce.`total`), '') AS DECIMAL(22,6)) AS `total`,
    struct(bronce.`id`, bronce.`frame_contract_id`, bronce.`item`, bronce.`product_id`, bronce.`quantity`, bronce.`price`, bronce.`total`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.farmacia.frame_contract_detail AS bronce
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
    CASE WHEN `frame_contract_id` IS NULL THEN 'campo_requerido:frame_contract_id' END,
    CASE WHEN NULLIF(TRIM(_original.`frame_contract_id`), '') IS NOT NULL AND `frame_contract_id` IS NULL THEN 'tipo_invalido:frame_contract_id' END,
    CASE WHEN `item` IS NULL THEN 'campo_requerido:item' END,
    CASE WHEN NULLIF(TRIM(_original.`item`), '') IS NOT NULL AND `item` IS NULL THEN 'tipo_invalido:item' END,
    CASE WHEN `product_id` IS NULL THEN 'campo_requerido:product_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_id`), '') IS NOT NULL AND `product_id` IS NULL THEN 'tipo_invalido:product_id' END,
    CASE WHEN `quantity` IS NULL THEN 'campo_requerido:quantity' END,
    CASE WHEN NULLIF(TRIM(_original.`quantity`), '') IS NOT NULL AND `quantity` IS NULL THEN 'tipo_invalido:quantity' END,
    CASE WHEN `price` IS NULL THEN 'campo_requerido:price' END,
    CASE WHEN (NULLIF(TRIM(_original.`price`), '') IS NOT NULL AND `price` IS NULL) OR length(regexp_extract(TRIM(_original.`price`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:price' END,
    CASE WHEN `total` IS NULL THEN 'campo_requerido:total' END,
    CASE WHEN (NULLIF(TRIM(_original.`total`), '') IS NOT NULL AND `total` IS NULL) OR length(regexp_extract(TRIM(_original.`total`), '[.]([0-9]*[1-9])0*$', 1)) > 6 THEN 'tipo_invalido:total' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW farmacia_frame_contract_detail_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM farmacia_frame_contract_detail_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['frame_contract_detail'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['frame_contract_detail'].rows AS completo
FROM farmacia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);
