-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE TEMPORARY VIEW cirugia_surgery_schedule_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`appointment_id`), '') AS INT) AS `appointment_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`account_number`), '') AS INT) AS `account_number`,
    TRY_CAST(NULLIF(TRIM(bronce.`affiliation_id`), '') AS INT) AS `affiliation_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`branch_id`), '') AS INT) AS `branch_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`anesthesia_type_id`), '') AS INT) AS `anesthesia_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_type_id`), '') AS INT) AS `surgery_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`monitoring_type_id`), '') AS INT) AS `monitoring_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`operating_room_id`), '') AS INT) AS `operating_room_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_shift_id`), '') AS INT) AS `surgery_shift_id`,
    NULLIF(TRIM(bronce.`surgeon_id`), '') AS `surgeon_id`,
    TRIM(bronce.`observations`) AS `observations`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_status_id`), '') AS SMALLINT) AS `surgery_status_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`appointment_id`, bronce.`account_number`, bronce.`affiliation_id`, bronce.`branch_id`, bronce.`anesthesia_type_id`, bronce.`surgery_type_id`, bronce.`monitoring_type_id`, bronce.`operating_room_id`, bronce.`surgery_shift_id`, bronce.`surgery_status_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.centro_quirurgico.surgery_schedule AS bronce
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
    CASE WHEN `appointment_id` IS NULL THEN 'campo_requerido:appointment_id' END,
    CASE WHEN NULLIF(TRIM(_original.`appointment_id`), '') IS NOT NULL AND `appointment_id` IS NULL THEN 'tipo_invalido:appointment_id' END,
    CASE WHEN `account_number` IS NULL THEN 'campo_requerido:account_number' END,
    CASE WHEN NULLIF(TRIM(_original.`account_number`), '') IS NOT NULL AND `account_number` IS NULL THEN 'tipo_invalido:account_number' END,
    CASE WHEN `affiliation_id` IS NULL THEN 'campo_requerido:affiliation_id' END,
    CASE WHEN NULLIF(TRIM(_original.`affiliation_id`), '') IS NOT NULL AND `affiliation_id` IS NULL THEN 'tipo_invalido:affiliation_id' END,
    CASE WHEN `branch_id` IS NULL THEN 'campo_requerido:branch_id' END,
    CASE WHEN NULLIF(TRIM(_original.`branch_id`), '') IS NOT NULL AND `branch_id` IS NULL THEN 'tipo_invalido:branch_id' END,
    CASE WHEN `anesthesia_type_id` IS NULL THEN 'campo_requerido:anesthesia_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`anesthesia_type_id`), '') IS NOT NULL AND `anesthesia_type_id` IS NULL THEN 'tipo_invalido:anesthesia_type_id' END,
    CASE WHEN `surgery_type_id` IS NULL THEN 'campo_requerido:surgery_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_type_id`), '') IS NOT NULL AND `surgery_type_id` IS NULL THEN 'tipo_invalido:surgery_type_id' END,
    CASE WHEN `monitoring_type_id` IS NULL THEN 'campo_requerido:monitoring_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`monitoring_type_id`), '') IS NOT NULL AND `monitoring_type_id` IS NULL THEN 'tipo_invalido:monitoring_type_id' END,
    CASE WHEN `operating_room_id` IS NULL THEN 'campo_requerido:operating_room_id' END,
    CASE WHEN NULLIF(TRIM(_original.`operating_room_id`), '') IS NOT NULL AND `operating_room_id` IS NULL THEN 'tipo_invalido:operating_room_id' END,
    CASE WHEN `surgery_shift_id` IS NULL THEN 'campo_requerido:surgery_shift_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_shift_id`), '') IS NOT NULL AND `surgery_shift_id` IS NULL THEN 'tipo_invalido:surgery_shift_id' END,
    CASE WHEN `surgeon_id` IS NULL THEN 'campo_requerido:surgeon_id' END,
    CASE WHEN `surgeon_id` IS NOT NULL AND NOT (lower(`surgeon_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:surgeon_id' END,
    CASE WHEN `surgery_status_id` IS NULL THEN 'campo_requerido:surgery_status_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_status_id`), '') IS NOT NULL AND `surgery_status_id` IS NULL THEN 'tipo_invalido:surgery_status_id' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NOT COALESCE((surgery_status_id IS NULL OR surgery_status_id IN (1, 2, 3)), false) THEN 'estado_cirugia_valido' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_schedule_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_schedule_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_schedule'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_schedule'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_schedule_eye_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_schedule_id`), '') AS INT) AS `surgery_schedule_id`,
    TRIM(bronce.`eye`) AS `eye`,
    TRIM(bronce.`diagnosis_code`) AS `diagnosis_code`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`surgery_schedule_id`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_schedule_eye AS bronce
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
    CASE WHEN `surgery_schedule_id` IS NULL THEN 'campo_requerido:surgery_schedule_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_schedule_id`), '') IS NOT NULL AND `surgery_schedule_id` IS NULL THEN 'tipo_invalido:surgery_schedule_id' END,
    CASE WHEN `eye` IS NULL THEN 'campo_requerido:eye' END,
    CASE WHEN `diagnosis_code` IS NULL THEN 'campo_requerido:diagnosis_code' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN NOT COALESCE((eye IS NULL OR eye IN ('OD', 'OI')), false) THEN 'ojo_valido' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_schedule_eye_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_schedule_eye_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_schedule_eye'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_schedule_eye'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_schedule_eye_procedure_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_schedule_eye_id`), '') AS INT) AS `surgery_schedule_eye_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`service_catalog_id`), '') AS INT) AS `service_catalog_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`item`), '') AS SMALLINT) AS `item`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`surgery_schedule_eye_id`, bronce.`service_catalog_id`, bronce.`item`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_schedule_eye_procedure AS bronce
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
    CASE WHEN `surgery_schedule_eye_id` IS NULL THEN 'campo_requerido:surgery_schedule_eye_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_schedule_eye_id`), '') IS NOT NULL AND `surgery_schedule_eye_id` IS NULL THEN 'tipo_invalido:surgery_schedule_eye_id' END,
    CASE WHEN `service_catalog_id` IS NULL THEN 'campo_requerido:service_catalog_id' END,
    CASE WHEN NULLIF(TRIM(_original.`service_catalog_id`), '') IS NOT NULL AND `service_catalog_id` IS NULL THEN 'tipo_invalido:service_catalog_id' END,
    CASE WHEN `item` IS NULL THEN 'campo_requerido:item' END,
    CASE WHEN NULLIF(TRIM(_original.`item`), '') IS NOT NULL AND `item` IS NULL THEN 'tipo_invalido:item' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_schedule_eye_procedure_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_schedule_eye_procedure_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_schedule_eye_procedure'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_schedule_eye_procedure'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_record_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRIM(bronce.`surgery_record_number`) AS `surgery_record_number`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_schedule_id`), '') AS INT) AS `surgery_schedule_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_date`), '') AS DATE) AS `surgery_date`,
    NULLIF(TRIM(bronce.`start_time`), '') AS `start_time`,
    NULLIF(TRIM(bronce.`end_time`), '') AS `end_time`,
    TRY_CAST(NULLIF(TRIM(bronce.`operating_room_id`), '') AS INT) AS `operating_room_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`anesthesia_type_id`), '') AS INT) AS `anesthesia_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_destination_id`), '') AS SMALLINT) AS `surgery_destination_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_reoperation`), '') AS BOOLEAN) AS `is_reoperation`,
    TRY_CAST(NULLIF(TRIM(bronce.`safe_surgery_checked`), '') AS BOOLEAN) AS `safe_surgery_checked`,
    TRIM(bronce.`surgical_procedure`) AS `surgical_procedure`,
    TRIM(bronce.`complications`) AS `complications`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`surgery_schedule_id`, bronce.`surgery_date`, bronce.`operating_room_id`, bronce.`anesthesia_type_id`, bronce.`surgery_destination_id`, bronce.`is_reoperation`, bronce.`safe_surgery_checked`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.centro_quirurgico.surgery_record AS bronce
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
    CASE WHEN `surgery_schedule_id` IS NULL THEN 'campo_requerido:surgery_schedule_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_schedule_id`), '') IS NOT NULL AND `surgery_schedule_id` IS NULL THEN 'tipo_invalido:surgery_schedule_id' END,
    CASE WHEN `surgery_date` IS NULL THEN 'campo_requerido:surgery_date' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_date`), '') IS NOT NULL AND `surgery_date` IS NULL THEN 'tipo_invalido:surgery_date' END,
    CASE WHEN `start_time` IS NULL THEN 'campo_requerido:start_time' END,
    CASE WHEN `start_time` IS NOT NULL AND NOT (`start_time` RLIKE '^(([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9]([.][0-9]{1,6})?)?|24:00(:00([.]0{1,6})?)?)$') THEN 'tipo_invalido:start_time' END,
    CASE WHEN `end_time` IS NULL THEN 'campo_requerido:end_time' END,
    CASE WHEN `end_time` IS NOT NULL AND NOT (`end_time` RLIKE '^(([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9]([.][0-9]{1,6})?)?|24:00(:00([.]0{1,6})?)?)$') THEN 'tipo_invalido:end_time' END,
    CASE WHEN `operating_room_id` IS NULL THEN 'campo_requerido:operating_room_id' END,
    CASE WHEN NULLIF(TRIM(_original.`operating_room_id`), '') IS NOT NULL AND `operating_room_id` IS NULL THEN 'tipo_invalido:operating_room_id' END,
    CASE WHEN `anesthesia_type_id` IS NULL THEN 'campo_requerido:anesthesia_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`anesthesia_type_id`), '') IS NOT NULL AND `anesthesia_type_id` IS NULL THEN 'tipo_invalido:anesthesia_type_id' END,
    CASE WHEN `surgery_destination_id` IS NULL THEN 'campo_requerido:surgery_destination_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_destination_id`), '') IS NOT NULL AND `surgery_destination_id` IS NULL THEN 'tipo_invalido:surgery_destination_id' END,
    CASE WHEN `is_reoperation` IS NULL THEN 'campo_requerido:is_reoperation' END,
    CASE WHEN NULLIF(TRIM(_original.`is_reoperation`), '') IS NOT NULL AND `is_reoperation` IS NULL THEN 'tipo_invalido:is_reoperation' END,
    CASE WHEN `safe_surgery_checked` IS NULL THEN 'campo_requerido:safe_surgery_checked' END,
    CASE WHEN NULLIF(TRIM(_original.`safe_surgery_checked`), '') IS NOT NULL AND `safe_surgery_checked` IS NULL THEN 'tipo_invalido:safe_surgery_checked' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NOT COALESCE((start_time IS NULL OR end_time IS NULL OR end_time > start_time), false) THEN 'orden_horas_cirugia' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_record_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_record_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_record'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_record'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_record_eye_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_record_id`), '') AS INT) AS `surgery_record_id`,
    TRIM(bronce.`eye`) AS `eye`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`surgery_record_id`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_record_eye AS bronce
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
    CASE WHEN `surgery_record_id` IS NULL THEN 'campo_requerido:surgery_record_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_record_id`), '') IS NOT NULL AND `surgery_record_id` IS NULL THEN 'tipo_invalido:surgery_record_id' END,
    CASE WHEN `eye` IS NULL THEN 'campo_requerido:eye' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN NOT COALESCE((eye IS NULL OR eye IN ('OD', 'OI')), false) THEN 'ojo_valido' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_record_eye_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_record_eye_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_record_eye'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_record_eye'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_record_eye_diagnosis_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_record_eye_id`), '') AS INT) AS `surgery_record_eye_id`,
    TRIM(bronce.`diagnosis_code`) AS `diagnosis_code`,
    TRY_CAST(NULLIF(TRIM(bronce.`item`), '') AS SMALLINT) AS `item`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`surgery_record_eye_id`, bronce.`item`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_record_eye_diagnosis AS bronce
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
    CASE WHEN `surgery_record_eye_id` IS NULL THEN 'campo_requerido:surgery_record_eye_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_record_eye_id`), '') IS NOT NULL AND `surgery_record_eye_id` IS NULL THEN 'tipo_invalido:surgery_record_eye_id' END,
    CASE WHEN `diagnosis_code` IS NULL THEN 'campo_requerido:diagnosis_code' END,
    CASE WHEN `item` IS NULL THEN 'campo_requerido:item' END,
    CASE WHEN NULLIF(TRIM(_original.`item`), '') IS NOT NULL AND `item` IS NULL THEN 'tipo_invalido:item' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_record_eye_diagnosis_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_record_eye_diagnosis_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_record_eye_diagnosis'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_record_eye_diagnosis'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_record_eye_procedure_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_record_eye_id`), '') AS INT) AS `surgery_record_eye_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`service_catalog_id`), '') AS INT) AS `service_catalog_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`item`), '') AS SMALLINT) AS `item`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`surgery_record_eye_id`, bronce.`service_catalog_id`, bronce.`item`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_record_eye_procedure AS bronce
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
    CASE WHEN `surgery_record_eye_id` IS NULL THEN 'campo_requerido:surgery_record_eye_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_record_eye_id`), '') IS NOT NULL AND `surgery_record_eye_id` IS NULL THEN 'tipo_invalido:surgery_record_eye_id' END,
    CASE WHEN `service_catalog_id` IS NULL THEN 'campo_requerido:service_catalog_id' END,
    CASE WHEN NULLIF(TRIM(_original.`service_catalog_id`), '') IS NOT NULL AND `service_catalog_id` IS NULL THEN 'tipo_invalido:service_catalog_id' END,
    CASE WHEN `item` IS NULL THEN 'campo_requerido:item' END,
    CASE WHEN NULLIF(TRIM(_original.`item`), '') IS NOT NULL AND `item` IS NULL THEN 'tipo_invalido:item' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_record_eye_procedure_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_record_eye_procedure_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_record_eye_procedure'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_record_eye_procedure'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_record_team_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_record_id`), '') AS INT) AS `surgery_record_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_team_role_id`), '') AS SMALLINT) AS `surgery_team_role_id`,
    NULLIF(TRIM(bronce.`user_id`), '') AS `user_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`surgery_record_id`, bronce.`surgery_team_role_id`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_record_team AS bronce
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
    CASE WHEN `surgery_record_id` IS NULL THEN 'campo_requerido:surgery_record_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_record_id`), '') IS NOT NULL AND `surgery_record_id` IS NULL THEN 'tipo_invalido:surgery_record_id' END,
    CASE WHEN `surgery_team_role_id` IS NULL THEN 'campo_requerido:surgery_team_role_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_team_role_id`), '') IS NOT NULL AND `surgery_team_role_id` IS NULL THEN 'tipo_invalido:surgery_team_role_id' END,
    CASE WHEN `user_id` IS NULL THEN 'campo_requerido:user_id' END,
    CASE WHEN `user_id` IS NOT NULL AND NOT (lower(`user_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:user_id' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_record_team_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_record_team_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_record_team'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_record_team'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_suspension_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_schedule_id`), '') AS INT) AS `surgery_schedule_id`,
    NULLIF(TRIM(bronce.`indicated_by`), '') AS `indicated_by`,
    TRIM(bronce.`observations`) AS `observations`,
    TRY_CAST(NULLIF(TRIM(bronce.`suspended_at`), '') AS DATE) AS `suspended_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRIM(bronce.`suspension_number`) AS `suspension_number`,
    struct(bronce.`id`, bronce.`surgery_schedule_id`, bronce.`suspended_at`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.centro_quirurgico.surgery_suspension AS bronce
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
    CASE WHEN `surgery_schedule_id` IS NULL THEN 'campo_requerido:surgery_schedule_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_schedule_id`), '') IS NOT NULL AND `surgery_schedule_id` IS NULL THEN 'tipo_invalido:surgery_schedule_id' END,
    CASE WHEN `indicated_by` IS NULL THEN 'campo_requerido:indicated_by' END,
    CASE WHEN `indicated_by` IS NOT NULL AND NOT (lower(`indicated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:indicated_by' END,
    CASE WHEN `suspended_at` IS NULL THEN 'campo_requerido:suspended_at' END,
    CASE WHEN NULLIF(TRIM(_original.`suspended_at`), '') IS NOT NULL AND `suspended_at` IS NULL THEN 'tipo_invalido:suspended_at' END,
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

CREATE TEMPORARY VIEW cirugia_surgery_suspension_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_suspension_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_suspension'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_suspension'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_suspension_detail_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`suspension_id`), '') AS INT) AS `suspension_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`suspension_reason_id`), '') AS INT) AS `suspension_reason_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`group_id`), '') AS SMALLINT) AS `group_id`,
    struct(bronce.`id`, bronce.`suspension_id`, bronce.`suspension_reason_id`, bronce.`group_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_suspension_detail AS bronce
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
    CASE WHEN `suspension_id` IS NULL THEN 'campo_requerido:suspension_id' END,
    CASE WHEN NULLIF(TRIM(_original.`suspension_id`), '') IS NOT NULL AND `suspension_id` IS NULL THEN 'tipo_invalido:suspension_id' END,
    CASE WHEN `suspension_reason_id` IS NULL THEN 'campo_requerido:suspension_reason_id' END,
    CASE WHEN NULLIF(TRIM(_original.`suspension_reason_id`), '') IS NOT NULL AND `suspension_reason_id` IS NULL THEN 'tipo_invalido:suspension_reason_id' END,
    CASE WHEN `group_id` IS NULL THEN 'campo_requerido:group_id' END,
    CASE WHEN NULLIF(TRIM(_original.`group_id`), '') IS NOT NULL AND `group_id` IS NULL THEN 'tipo_invalido:group_id' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_suspension_detail_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_suspension_detail_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_suspension_detail'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_suspension_detail'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_suspension_group_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS SMALLINT) AS `id`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`position`), '') AS SMALLINT) AS `position`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    struct(bronce.`id`, bronce.`position`, bronce.`is_active`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_suspension_group AS bronce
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
    CASE WHEN `position` IS NULL THEN 'campo_requerido:position' END,
    CASE WHEN NULLIF(TRIM(_original.`position`), '') IS NOT NULL AND `position` IS NULL THEN 'tipo_invalido:position' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_suspension_group_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_suspension_group_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_suspension_group'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_suspension_group'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_suspension_reason_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`group_id`), '') AS SMALLINT) AS `group_id`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`position`), '') AS SMALLINT) AS `position`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    struct(bronce.`id`, bronce.`group_id`, bronce.`position`, bronce.`is_active`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_suspension_reason AS bronce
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
    CASE WHEN `group_id` IS NULL THEN 'campo_requerido:group_id' END,
    CASE WHEN NULLIF(TRIM(_original.`group_id`), '') IS NOT NULL AND `group_id` IS NULL THEN 'tipo_invalido:group_id' END,
    CASE WHEN `name` IS NULL THEN 'campo_requerido:name' END,
    CASE WHEN `position` IS NULL THEN 'campo_requerido:position' END,
    CASE WHEN NULLIF(TRIM(_original.`position`), '') IS NOT NULL AND `position` IS NULL THEN 'tipo_invalido:position' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_suspension_reason_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_suspension_reason_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_suspension_reason'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_suspension_reason'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_anesthesia_type_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`anesthesia_type_id`), '') AS SMALLINT) AS `anesthesia_type_id`,
    TRIM(bronce.`anesthesia_type_name`) AS `anesthesia_type_name`,
    struct(bronce.`anesthesia_type_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.anesthesia_type AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `anesthesia_type_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `anesthesia_type_id` IS NULL THEN 'clave_requerida:anesthesia_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`anesthesia_type_id`), '') IS NOT NULL AND `anesthesia_type_id` IS NULL THEN 'tipo_invalido:anesthesia_type_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `anesthesia_type_name` IS NULL THEN 'campo_requerido:anesthesia_type_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_anesthesia_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_anesthesia_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['anesthesia_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['anesthesia_type'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_operating_room_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`branch_id`), '') AS INT) AS `branch_id`,
    TRIM(bronce.`code`) AS `code`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`branch_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.operating_room AS bronce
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
    CASE WHEN `branch_id` IS NULL THEN 'campo_requerido:branch_id' END,
    CASE WHEN NULLIF(TRIM(_original.`branch_id`), '') IS NOT NULL AND `branch_id` IS NULL THEN 'tipo_invalido:branch_id' END,
    CASE WHEN `name` IS NULL THEN 'campo_requerido:name' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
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

CREATE TEMPORARY VIEW cirugia_operating_room_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_operating_room_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['operating_room'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['operating_room'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_destination_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_destination_id`), '') AS SMALLINT) AS `surgery_destination_id`,
    TRIM(bronce.`surgery_destination_name`) AS `surgery_destination_name`,
    struct(bronce.`surgery_destination_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_destination AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `surgery_destination_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `surgery_destination_id` IS NULL THEN 'clave_requerida:surgery_destination_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_destination_id`), '') IS NOT NULL AND `surgery_destination_id` IS NULL THEN 'tipo_invalido:surgery_destination_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `surgery_destination_name` IS NULL THEN 'campo_requerido:surgery_destination_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_destination_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_destination_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_destination'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_destination'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_monitoring_type_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`monitoring_type_id`), '') AS SMALLINT) AS `monitoring_type_id`,
    TRIM(bronce.`monitoring_type_name`) AS `monitoring_type_name`,
    struct(bronce.`monitoring_type_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_monitoring_type AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `monitoring_type_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `monitoring_type_id` IS NULL THEN 'clave_requerida:monitoring_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`monitoring_type_id`), '') IS NOT NULL AND `monitoring_type_id` IS NULL THEN 'tipo_invalido:monitoring_type_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `monitoring_type_name` IS NULL THEN 'campo_requerido:monitoring_type_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_monitoring_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_monitoring_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_monitoring_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_monitoring_type'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_shift_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_shift_id`), '') AS SMALLINT) AS `surgery_shift_id`,
    TRIM(bronce.`surgery_shift_name`) AS `surgery_shift_name`,
    struct(bronce.`surgery_shift_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_shift AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `surgery_shift_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `surgery_shift_id` IS NULL THEN 'clave_requerida:surgery_shift_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_shift_id`), '') IS NOT NULL AND `surgery_shift_id` IS NULL THEN 'tipo_invalido:surgery_shift_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `surgery_shift_name` IS NULL THEN 'campo_requerido:surgery_shift_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_shift_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_shift_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_shift'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_shift'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_team_role_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_team_role_id`), '') AS SMALLINT) AS `surgery_team_role_id`,
    TRIM(bronce.`surgery_team_role_name`) AS `surgery_team_role_name`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_required`), '') AS BOOLEAN) AS `is_required`,
    TRY_CAST(NULLIF(TRIM(bronce.`position`), '') AS SMALLINT) AS `position`,
    struct(bronce.`surgery_team_role_id`, bronce.`is_required`, bronce.`position`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_team_role AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `surgery_team_role_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `surgery_team_role_id` IS NULL THEN 'clave_requerida:surgery_team_role_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_team_role_id`), '') IS NOT NULL AND `surgery_team_role_id` IS NULL THEN 'tipo_invalido:surgery_team_role_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `surgery_team_role_name` IS NULL THEN 'campo_requerido:surgery_team_role_name' END,
    CASE WHEN `is_required` IS NULL THEN 'campo_requerido:is_required' END,
    CASE WHEN NULLIF(TRIM(_original.`is_required`), '') IS NOT NULL AND `is_required` IS NULL THEN 'tipo_invalido:is_required' END,
    CASE WHEN `position` IS NULL THEN 'campo_requerido:position' END,
    CASE WHEN NULLIF(TRIM(_original.`position`), '') IS NOT NULL AND `position` IS NULL THEN 'tipo_invalido:position' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_team_role_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_team_role_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_team_role'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_team_role'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW cirugia_surgery_type_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`surgery_type_id`), '') AS SMALLINT) AS `surgery_type_id`,
    TRIM(bronce.`surgery_type_name`) AS `surgery_type_name`,
    struct(bronce.`surgery_type_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.centro_quirurgico.surgery_type AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `surgery_type_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `surgery_type_id` IS NULL THEN 'clave_requerida:surgery_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`surgery_type_id`), '') IS NOT NULL AND `surgery_type_id` IS NULL THEN 'tipo_invalido:surgery_type_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `surgery_type_name` IS NULL THEN 'campo_requerido:surgery_type_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW cirugia_surgery_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM cirugia_surgery_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['surgery_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['surgery_type'].rows AS completo
FROM cirugia_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);
