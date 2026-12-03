-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE TEMPORARY VIEW agenda_appointment_status_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS SMALLINT) AS `id`,
    TRIM(bronce.`code`) AS `code`,
    TRIM(bronce.`name`) AS `name`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    struct(bronce.`id`, bronce.`is_active`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.agendamiento_medico.appointment_status AS bronce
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
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW agenda_appointment_status_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM agenda_appointment_status_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['appointment_status'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['appointment_status'].rows AS completo
FROM agenda_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW agenda_appointments_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`affiliation_id`), '') AS INT) AS `affiliation_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`physician_schedule_block_id`), '') AS INT) AS `physician_schedule_block_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`appointment_date`), '') AS DATE) AS `appointment_date`,
    NULLIF(TRIM(bronce.`start_time`), '') AS `start_time`,
    NULLIF(TRIM(bronce.`end_time`), '') AS `end_time`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`appointment_status_id`), '') AS SMALLINT) AS `appointment_status_id`,
    TRIM(bronce.`no_show_reason`) AS `no_show_reason`,
    struct(bronce.`id`, bronce.`affiliation_id`, bronce.`physician_schedule_block_id`, bronce.`appointment_date`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`appointment_status_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.agendamiento_medico.appointments AS bronce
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
    CASE WHEN `affiliation_id` IS NULL THEN 'campo_requerido:affiliation_id' END,
    CASE WHEN NULLIF(TRIM(_original.`affiliation_id`), '') IS NOT NULL AND `affiliation_id` IS NULL THEN 'tipo_invalido:affiliation_id' END,
    CASE WHEN `physician_schedule_block_id` IS NULL THEN 'campo_requerido:physician_schedule_block_id' END,
    CASE WHEN NULLIF(TRIM(_original.`physician_schedule_block_id`), '') IS NOT NULL AND `physician_schedule_block_id` IS NULL THEN 'tipo_invalido:physician_schedule_block_id' END,
    CASE WHEN `appointment_date` IS NULL THEN 'campo_requerido:appointment_date' END,
    CASE WHEN NULLIF(TRIM(_original.`appointment_date`), '') IS NOT NULL AND `appointment_date` IS NULL THEN 'tipo_invalido:appointment_date' END,
    CASE WHEN `start_time` IS NULL THEN 'campo_requerido:start_time' END,
    CASE WHEN `start_time` IS NOT NULL AND NOT (`start_time` RLIKE '^(([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9]([.][0-9]{1,6})?)?|24:00(:00([.]0{1,6})?)?)$') THEN 'tipo_invalido:start_time' END,
    CASE WHEN `end_time` IS NULL THEN 'campo_requerido:end_time' END,
    CASE WHEN `end_time` IS NOT NULL AND NOT (`end_time` RLIKE '^(([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9]([.][0-9]{1,6})?)?|24:00(:00([.]0{1,6})?)?)$') THEN 'tipo_invalido:end_time' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN `appointment_status_id` IS NULL THEN 'campo_requerido:appointment_status_id' END,
    CASE WHEN NULLIF(TRIM(_original.`appointment_status_id`), '') IS NOT NULL AND `appointment_status_id` IS NULL THEN 'tipo_invalido:appointment_status_id' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN NOT COALESCE((start_time IS NULL OR end_time IS NULL OR end_time > start_time), false) THEN 'horario_invertido' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW agenda_appointments_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM agenda_appointments_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['appointments'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['appointments'].rows AS completo
FROM agenda_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW agenda_physician_schedule_blocks_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    NULLIF(TRIM(bronce.`physician_user_id`), '') AS `physician_user_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`schedule_date`), '') AS DATE) AS `schedule_date`,
    NULLIF(TRIM(bronce.`start_time`), '') AS `start_time`,
    NULLIF(TRIM(bronce.`end_time`), '') AS `end_time`,
    TRY_CAST(NULLIF(TRIM(bronce.`clinical_shift_id`), '') AS INT) AS `clinical_shift_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`clinical_specialty_id`), '') AS INT) AS `clinical_specialty_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`clinical_office_id`), '') AS INT) AS `clinical_office_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`branch_id`), '') AS INT) AS `branch_id`,
    struct(bronce.`id`, bronce.`schedule_date`, bronce.`clinical_shift_id`, bronce.`clinical_specialty_id`, bronce.`clinical_office_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`branch_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.agendamiento_medico.physician_schedule_blocks AS bronce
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
    CASE WHEN `physician_user_id` IS NULL THEN 'campo_requerido:physician_user_id' END,
    CASE WHEN `physician_user_id` IS NOT NULL AND NOT (lower(`physician_user_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:physician_user_id' END,
    CASE WHEN `schedule_date` IS NULL THEN 'campo_requerido:schedule_date' END,
    CASE WHEN NULLIF(TRIM(_original.`schedule_date`), '') IS NOT NULL AND `schedule_date` IS NULL THEN 'tipo_invalido:schedule_date' END,
    CASE WHEN `start_time` IS NULL THEN 'campo_requerido:start_time' END,
    CASE WHEN `start_time` IS NOT NULL AND NOT (`start_time` RLIKE '^(([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9]([.][0-9]{1,6})?)?|24:00(:00([.]0{1,6})?)?)$') THEN 'tipo_invalido:start_time' END,
    CASE WHEN `end_time` IS NULL THEN 'campo_requerido:end_time' END,
    CASE WHEN `end_time` IS NOT NULL AND NOT (`end_time` RLIKE '^(([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9]([.][0-9]{1,6})?)?|24:00(:00([.]0{1,6})?)?)$') THEN 'tipo_invalido:end_time' END,
    CASE WHEN NULLIF(TRIM(_original.`clinical_shift_id`), '') IS NOT NULL AND `clinical_shift_id` IS NULL THEN 'tipo_invalido:clinical_shift_id' END,
    CASE WHEN `clinical_specialty_id` IS NULL THEN 'campo_requerido:clinical_specialty_id' END,
    CASE WHEN NULLIF(TRIM(_original.`clinical_specialty_id`), '') IS NOT NULL AND `clinical_specialty_id` IS NULL THEN 'tipo_invalido:clinical_specialty_id' END,
    CASE WHEN `clinical_office_id` IS NULL THEN 'campo_requerido:clinical_office_id' END,
    CASE WHEN NULLIF(TRIM(_original.`clinical_office_id`), '') IS NOT NULL AND `clinical_office_id` IS NULL THEN 'tipo_invalido:clinical_office_id' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN `branch_id` IS NULL THEN 'campo_requerido:branch_id' END,
    CASE WHEN NULLIF(TRIM(_original.`branch_id`), '') IS NOT NULL AND `branch_id` IS NULL THEN 'tipo_invalido:branch_id' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN NOT COALESCE((start_time IS NULL OR end_time IS NULL OR end_time > start_time), false) THEN 'horario_invertido' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW agenda_physician_schedule_blocks_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM agenda_physician_schedule_blocks_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['physician_schedule_blocks'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['physician_schedule_blocks'].rows AS completo
FROM agenda_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW agenda_appointment_reschedules_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`appointment_id`), '') AS INT) AS `appointment_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`account_number`), '') AS INT) AS `account_number`,
    TRY_CAST(NULLIF(TRIM(bronce.`old_appointment_date`), '') AS DATE) AS `old_appointment_date`,
    TRY_CAST(NULLIF(TRIM(bronce.`new_appointment_date`), '') AS DATE) AS `new_appointment_date`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`appointment_id`, bronce.`account_number`, bronce.`old_appointment_date`, bronce.`new_appointment_date`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.agendamiento_medico.appointment_reschedules AS bronce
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
    CASE WHEN NULLIF(TRIM(_original.`account_number`), '') IS NOT NULL AND `account_number` IS NULL THEN 'tipo_invalido:account_number' END,
    CASE WHEN `old_appointment_date` IS NULL THEN 'campo_requerido:old_appointment_date' END,
    CASE WHEN NULLIF(TRIM(_original.`old_appointment_date`), '') IS NOT NULL AND `old_appointment_date` IS NULL THEN 'tipo_invalido:old_appointment_date' END,
    CASE WHEN `new_appointment_date` IS NULL THEN 'campo_requerido:new_appointment_date' END,
    CASE WHEN NULLIF(TRIM(_original.`new_appointment_date`), '') IS NOT NULL AND `new_appointment_date` IS NULL THEN 'tipo_invalido:new_appointment_date' END,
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

CREATE TEMPORARY VIEW agenda_appointment_reschedules_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM agenda_appointment_reschedules_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['appointment_reschedules'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['appointment_reschedules'].rows AS completo
FROM agenda_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW agenda_recurring_fixed_holidays_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`month`), '') AS INT) AS `month`,
    TRY_CAST(NULLIF(TRIM(bronce.`day`), '') AS INT) AS `day`,
    TRIM(bronce.`name`) AS `name`,
    struct(bronce.`id`, bronce.`month`, bronce.`day`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.agendamiento_medico.recurring_fixed_holidays AS bronce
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
    CASE WHEN `month` IS NULL THEN 'campo_requerido:month' END,
    CASE WHEN NULLIF(TRIM(_original.`month`), '') IS NOT NULL AND `month` IS NULL THEN 'tipo_invalido:month' END,
    CASE WHEN `day` IS NULL THEN 'campo_requerido:day' END,
    CASE WHEN NULLIF(TRIM(_original.`day`), '') IS NOT NULL AND `day` IS NULL THEN 'tipo_invalido:day' END,
    CASE WHEN `name` IS NULL THEN 'campo_requerido:name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW agenda_recurring_fixed_holidays_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM agenda_recurring_fixed_holidays_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['recurring_fixed_holidays'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['recurring_fixed_holidays'].rows AS completo
FROM agenda_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW agenda_specific_year_holidays_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`date`), '') AS DATE) AS `date`,
    TRIM(bronce.`name`) AS `name`,
    TRIM(bronce.`type`) AS `type`,
    struct(bronce.`id`, bronce.`date`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.agendamiento_medico.specific_year_holidays AS bronce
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
    CASE WHEN `date` IS NULL THEN 'campo_requerido:date' END,
    CASE WHEN NULLIF(TRIM(_original.`date`), '') IS NOT NULL AND `date` IS NULL THEN 'tipo_invalido:date' END,
    CASE WHEN `name` IS NULL THEN 'campo_requerido:name' END,
    CASE WHEN `type` IS NULL THEN 'campo_requerido:type' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW agenda_specific_year_holidays_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM agenda_specific_year_holidays_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['specific_year_holidays'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['specific_year_holidays'].rows AS completo
FROM agenda_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);
