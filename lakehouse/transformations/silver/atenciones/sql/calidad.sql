-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE TEMPORARY VIEW atenciones_clinical_attention_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`account_number`), '') AS INT) AS `account_number`,
    TRY_CAST(NULLIF(TRIM(bronce.`appointment_id`), '') AS INT) AS `appointment_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`service_catalog_id`), '') AS INT) AS `service_catalog_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`financing_source_id`), '') AS INT) AS `financing_source_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`product_plan_id`), '') AS INT) AS `product_plan_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`affiliation_id`), '') AS INT) AS `affiliation_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`admission_date`), '') AS DATE) AS `admission_date`,
    NULLIF(TRIM(bronce.`admission_time`), '') AS `admission_time`,
    TRY_CAST(NULLIF(TRIM(bronce.`clinical_specialty_id`), '') AS INT) AS `clinical_specialty_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`clinical_office_id`), '') AS INT) AS `clinical_office_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`total_exonerated`), '') AS DECIMAL(10,2)) AS `total_exonerated`,
    TRY_CAST(NULLIF(TRIM(bronce.`total_insured`), '') AS DECIMAL(10,2)) AS `total_insured`,
    TRY_CAST(NULLIF(TRIM(bronce.`total_paid`), '') AS DECIMAL(10,2)) AS `total_paid`,
    TRY_CAST(NULLIF(TRIM(bronce.`total_to_pay`), '') AS DECIMAL(10,2)) AS `total_to_pay`,
    TRY_CAST(NULLIF(TRIM(bronce.`payment_status_type_id`), '') AS INT) AS `payment_status_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`account_number`, bronce.`appointment_id`, bronce.`service_catalog_id`, bronce.`financing_source_id`, bronce.`product_plan_id`, bronce.`affiliation_id`, bronce.`admission_date`, bronce.`clinical_specialty_id`, bronce.`clinical_office_id`, bronce.`total_exonerated`, bronce.`total_insured`, bronce.`total_paid`, bronce.`total_to_pay`, bronce.`payment_status_type_id`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.atenciones.clinical_attention AS bronce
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
    CASE WHEN NULLIF(TRIM(_original.`account_number`), '') IS NOT NULL AND `account_number` IS NULL THEN 'tipo_invalido:account_number' END,
    CASE WHEN NULLIF(TRIM(_original.`appointment_id`), '') IS NOT NULL AND `appointment_id` IS NULL THEN 'tipo_invalido:appointment_id' END,
    CASE WHEN NULLIF(TRIM(_original.`service_catalog_id`), '') IS NOT NULL AND `service_catalog_id` IS NULL THEN 'tipo_invalido:service_catalog_id' END,
    CASE WHEN NULLIF(TRIM(_original.`financing_source_id`), '') IS NOT NULL AND `financing_source_id` IS NULL THEN 'tipo_invalido:financing_source_id' END,
    CASE WHEN NULLIF(TRIM(_original.`product_plan_id`), '') IS NOT NULL AND `product_plan_id` IS NULL THEN 'tipo_invalido:product_plan_id' END,
    CASE WHEN NULLIF(TRIM(_original.`affiliation_id`), '') IS NOT NULL AND `affiliation_id` IS NULL THEN 'tipo_invalido:affiliation_id' END,
    CASE WHEN NULLIF(TRIM(_original.`admission_date`), '') IS NOT NULL AND `admission_date` IS NULL THEN 'tipo_invalido:admission_date' END,
    CASE WHEN `admission_time` IS NOT NULL AND NOT (`admission_time` RLIKE '^(([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9]([.][0-9]{1,6})?)?|24:00(:00([.]0{1,6})?)?)$') THEN 'tipo_invalido:admission_time' END,
    CASE WHEN NULLIF(TRIM(_original.`clinical_specialty_id`), '') IS NOT NULL AND `clinical_specialty_id` IS NULL THEN 'tipo_invalido:clinical_specialty_id' END,
    CASE WHEN NULLIF(TRIM(_original.`clinical_office_id`), '') IS NOT NULL AND `clinical_office_id` IS NULL THEN 'tipo_invalido:clinical_office_id' END,
    CASE WHEN (NULLIF(TRIM(_original.`total_exonerated`), '') IS NOT NULL AND `total_exonerated` IS NULL) OR length(regexp_extract(TRIM(_original.`total_exonerated`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:total_exonerated' END,
    CASE WHEN (NULLIF(TRIM(_original.`total_insured`), '') IS NOT NULL AND `total_insured` IS NULL) OR length(regexp_extract(TRIM(_original.`total_insured`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:total_insured' END,
    CASE WHEN (NULLIF(TRIM(_original.`total_paid`), '') IS NOT NULL AND `total_paid` IS NULL) OR length(regexp_extract(TRIM(_original.`total_paid`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:total_paid' END,
    CASE WHEN (NULLIF(TRIM(_original.`total_to_pay`), '') IS NOT NULL AND `total_to_pay` IS NULL) OR length(regexp_extract(TRIM(_original.`total_to_pay`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:total_to_pay' END,
    CASE WHEN NULLIF(TRIM(_original.`payment_status_type_id`), '') IS NOT NULL AND `payment_status_type_id` IS NULL THEN 'tipo_invalido:payment_status_type_id' END,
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

CREATE TEMPORARY VIEW atenciones_clinical_attention_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_clinical_attention_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['clinical_attention'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['clinical_attention'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_clinical_encounter_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`clinical_attention_id`), '') AS INT) AS `clinical_attention_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`encounter_status_id`), '') AS SMALLINT) AS `encounter_status_id`,
    NULLIF(TRIM(bronce.`physician_user_id`), '') AS `physician_user_id`,
    NULLIF(TRIM(bronce.`resident_user_id`), '') AS `resident_user_id`,
    NULLIF(TRIM(bronce.`technologist_user_id`), '') AS `technologist_user_id`,
    NULLIF(TRIM(bronce.`triage_user_id`), '') AS `triage_user_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`triage_at`), '') AS TIMESTAMP) AS `triage_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`attended_at`), '') AS TIMESTAMP) AS `attended_at`,
    TRIM(bronce.`observations`) AS `observations`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`refraction_at`), '') AS TIMESTAMP) AS `refraction_at`,
    NULLIF(TRIM(bronce.`optometer_user_id`), '') AS `optometer_user_id`,
    struct(bronce.`id`, bronce.`clinical_attention_id`, bronce.`encounter_status_id`, bronce.`triage_at`, bronce.`attended_at`, bronce.`is_active`, bronce.`created_at`, bronce.`updated_at`, bronce.`refraction_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.atenciones.clinical_encounter AS bronce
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
    CASE WHEN `clinical_attention_id` IS NULL THEN 'campo_requerido:clinical_attention_id' END,
    CASE WHEN NULLIF(TRIM(_original.`clinical_attention_id`), '') IS NOT NULL AND `clinical_attention_id` IS NULL THEN 'tipo_invalido:clinical_attention_id' END,
    CASE WHEN `encounter_status_id` IS NULL THEN 'campo_requerido:encounter_status_id' END,
    CASE WHEN NULLIF(TRIM(_original.`encounter_status_id`), '') IS NOT NULL AND `encounter_status_id` IS NULL THEN 'tipo_invalido:encounter_status_id' END,
    CASE WHEN `physician_user_id` IS NOT NULL AND NOT (lower(`physician_user_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:physician_user_id' END,
    CASE WHEN `resident_user_id` IS NOT NULL AND NOT (lower(`resident_user_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:resident_user_id' END,
    CASE WHEN `technologist_user_id` IS NOT NULL AND NOT (lower(`technologist_user_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:technologist_user_id' END,
    CASE WHEN `triage_user_id` IS NOT NULL AND NOT (lower(`triage_user_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:triage_user_id' END,
    CASE WHEN NULLIF(TRIM(_original.`triage_at`), '') IS NOT NULL AND `triage_at` IS NULL THEN 'tipo_invalido:triage_at' END,
    CASE WHEN NULLIF(TRIM(_original.`attended_at`), '') IS NOT NULL AND `attended_at` IS NULL THEN 'tipo_invalido:attended_at' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NULLIF(TRIM(_original.`refraction_at`), '') IS NOT NULL AND `refraction_at` IS NULL THEN 'tipo_invalido:refraction_at' END,
    CASE WHEN `optometer_user_id` IS NOT NULL AND NOT (lower(`optometer_user_id`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:optometer_user_id' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN filter(array(
    CASE WHEN NOT COALESCE((attended_at IS NULL OR triage_at IS NOT NULL), false) THEN 'atencion_sin_marca_triaje' END,
    CASE WHEN NOT COALESCE((attended_at IS NULL OR triage_at IS NULL OR triage_at <= attended_at), false) THEN 'triaje_posterior_atencion' END,
    CASE WHEN NOT COALESCE((attended_at IS NULL OR refraction_at IS NULL OR refraction_at <= attended_at), false) THEN 'refraccion_posterior_atencion' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_clinical_encounter_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_clinical_encounter_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['clinical_encounter'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['clinical_encounter'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_encounter_triage_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`encounter_id`), '') AS INT) AS `encounter_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`systolic_pressure`), '') AS SMALLINT) AS `systolic_pressure`,
    TRY_CAST(NULLIF(TRIM(bronce.`diastolic_pressure`), '') AS SMALLINT) AS `diastolic_pressure`,
    TRY_CAST(NULLIF(TRIM(bronce.`heart_rate`), '') AS SMALLINT) AS `heart_rate`,
    TRY_CAST(NULLIF(TRIM(bronce.`temperature`), '') AS DECIMAL(4,1)) AS `temperature`,
    TRY_CAST(NULLIF(TRIM(bronce.`weight`), '') AS DECIMAL(5,2)) AS `weight`,
    TRY_CAST(NULLIF(TRIM(bronce.`height`), '') AS DECIMAL(5,2)) AS `height`,
    TRIM(bronce.`notes`) AS `notes`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`encounter_id`, bronce.`systolic_pressure`, bronce.`diastolic_pressure`, bronce.`heart_rate`, bronce.`temperature`, bronce.`weight`, bronce.`height`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.atenciones.encounter_triage AS bronce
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
    CASE WHEN `encounter_id` IS NULL THEN 'campo_requerido:encounter_id' END,
    CASE WHEN NULLIF(TRIM(_original.`encounter_id`), '') IS NOT NULL AND `encounter_id` IS NULL THEN 'tipo_invalido:encounter_id' END,
    CASE WHEN NULLIF(TRIM(_original.`systolic_pressure`), '') IS NOT NULL AND `systolic_pressure` IS NULL THEN 'tipo_invalido:systolic_pressure' END,
    CASE WHEN NULLIF(TRIM(_original.`diastolic_pressure`), '') IS NOT NULL AND `diastolic_pressure` IS NULL THEN 'tipo_invalido:diastolic_pressure' END,
    CASE WHEN NULLIF(TRIM(_original.`heart_rate`), '') IS NOT NULL AND `heart_rate` IS NULL THEN 'tipo_invalido:heart_rate' END,
    CASE WHEN (NULLIF(TRIM(_original.`temperature`), '') IS NOT NULL AND `temperature` IS NULL) OR length(regexp_extract(TRIM(_original.`temperature`), '[.]([0-9]*[1-9])0*$', 1)) > 1 THEN 'tipo_invalido:temperature' END,
    CASE WHEN (NULLIF(TRIM(_original.`weight`), '') IS NOT NULL AND `weight` IS NULL) OR length(regexp_extract(TRIM(_original.`weight`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:weight' END,
    CASE WHEN (NULLIF(TRIM(_original.`height`), '') IS NOT NULL AND `height` IS NULL) OR length(regexp_extract(TRIM(_original.`height`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:height' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_encounter_triage_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_encounter_triage_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['encounter_triage'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['encounter_triage'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_encounter_anamnesis_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`encounter_id`), '') AS INT) AS `encounter_id`,
    TRIM(bronce.`reason`) AS `reason`,
    TRIM(bronce.`ocular_surgery_laser`) AS `ocular_surgery_laser`,
    TRIM(bronce.`current_illness`) AS `current_illness`,
    TRIM(bronce.`lenses`) AS `lenses`,
    TRIM(bronce.`family_history`) AS `family_history`,
    TRIM(bronce.`last_eye_exam`) AS `last_eye_exam`,
    TRIM(bronce.`ram`) AS `ram`,
    TRIM(bronce.`uses_drops`) AS `uses_drops`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`encounter_id`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.atenciones.encounter_anamnesis AS bronce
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
    CASE WHEN `encounter_id` IS NULL THEN 'campo_requerido:encounter_id' END,
    CASE WHEN NULLIF(TRIM(_original.`encounter_id`), '') IS NOT NULL AND `encounter_id` IS NULL THEN 'tipo_invalido:encounter_id' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_encounter_anamnesis_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_encounter_anamnesis_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['encounter_anamnesis'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['encounter_anamnesis'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_encounter_exam_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`encounter_id`), '') AS INT) AS `encounter_id`,
    TRIM(bronce.`eye`) AS `eye`,
    TRIM(bronce.`uncorrected_va`) AS `uncorrected_va`,
    TRIM(bronce.`corrected_va`) AS `corrected_va`,
    TRIM(bronce.`pinhole`) AS `pinhole`,
    TRIM(bronce.`iop`) AS `iop`,
    TRIM(bronce.`anterior_segment`) AS `anterior_segment`,
    TRIM(bronce.`fundus`) AS `fundus`,
    TRIM(bronce.`optic_nerve`) AS `optic_nerve`,
    TRIM(bronce.`specialty_fields`) AS `specialty_fields`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    struct(bronce.`id`, bronce.`encounter_id`, bronce.`created_at`, bronce.`updated_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.atenciones.encounter_exam AS bronce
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
    CASE WHEN `encounter_id` IS NULL THEN 'campo_requerido:encounter_id' END,
    CASE WHEN NULLIF(TRIM(_original.`encounter_id`), '') IS NOT NULL AND `encounter_id` IS NULL THEN 'tipo_invalido:encounter_id' END,
    CASE WHEN `eye` IS NULL THEN 'campo_requerido:eye' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NOT COALESCE((eye IS NULL OR eye IN ('OD', 'OI')), false) THEN 'ojo_valido' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_encounter_exam_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_encounter_exam_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['encounter_exam'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['encounter_exam'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_encounter_diagnosis_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`encounter_id`), '') AS INT) AS `encounter_id`,
    TRIM(bronce.`cie10_code`) AS `cie10_code`,
    TRIM(bronce.`eye`) AS `eye`,
    TRY_CAST(NULLIF(TRIM(bronce.`diagnosis_type_id`), '') AS SMALLINT) AS `diagnosis_type_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`diagnosis_rank_id`), '') AS SMALLINT) AS `diagnosis_rank_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`encounter_id`, bronce.`diagnosis_type_id`, bronce.`diagnosis_rank_id`, bronce.`is_active`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.atenciones.encounter_diagnosis AS bronce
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
    CASE WHEN `encounter_id` IS NULL THEN 'campo_requerido:encounter_id' END,
    CASE WHEN NULLIF(TRIM(_original.`encounter_id`), '') IS NOT NULL AND `encounter_id` IS NULL THEN 'tipo_invalido:encounter_id' END,
    CASE WHEN `cie10_code` IS NULL THEN 'campo_requerido:cie10_code' END,
    CASE WHEN `eye` IS NULL THEN 'campo_requerido:eye' END,
    CASE WHEN `diagnosis_type_id` IS NULL THEN 'campo_requerido:diagnosis_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`diagnosis_type_id`), '') IS NOT NULL AND `diagnosis_type_id` IS NULL THEN 'tipo_invalido:diagnosis_type_id' END,
    CASE WHEN `diagnosis_rank_id` IS NULL THEN 'campo_requerido:diagnosis_rank_id' END,
    CASE WHEN NULLIF(TRIM(_original.`diagnosis_rank_id`), '') IS NOT NULL AND `diagnosis_rank_id` IS NULL THEN 'tipo_invalido:diagnosis_rank_id' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN NOT COALESCE((eye IS NULL OR eye IN ('OD', 'OI', 'NA')), false) THEN 'ojo_valido' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_encounter_diagnosis_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_encounter_diagnosis_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['encounter_diagnosis'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['encounter_diagnosis'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_encounter_procedure_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`encounter_id`), '') AS INT) AS `encounter_id`,
    TRIM(bronce.`procedure_code`) AS `procedure_code`,
    TRIM(bronce.`eye`) AS `eye`,
    TRY_CAST(NULLIF(TRIM(bronce.`diagnosis_id`), '') AS INT) AS `diagnosis_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`encounter_id`, bronce.`diagnosis_id`, bronce.`is_active`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.atenciones.encounter_procedure AS bronce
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
    CASE WHEN `encounter_id` IS NULL THEN 'campo_requerido:encounter_id' END,
    CASE WHEN NULLIF(TRIM(_original.`encounter_id`), '') IS NOT NULL AND `encounter_id` IS NULL THEN 'tipo_invalido:encounter_id' END,
    CASE WHEN `procedure_code` IS NULL THEN 'campo_requerido:procedure_code' END,
    CASE WHEN `eye` IS NULL THEN 'campo_requerido:eye' END,
    CASE WHEN NULLIF(TRIM(_original.`diagnosis_id`), '') IS NOT NULL AND `diagnosis_id` IS NULL THEN 'tipo_invalido:diagnosis_id' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN NOT COALESCE((eye IS NULL OR eye IN ('OD', 'OI', 'NA')), false) THEN 'ojo_valido' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_encounter_procedure_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_encounter_procedure_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['encounter_procedure'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['encounter_procedure'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_encounter_refraction_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`encounter_id`), '') AS INT) AS `encounter_id`,
    TRIM(bronce.`refraction_number`) AS `refraction_number`,
    TRIM(bronce.`spherical_equiv_od`) AS `spherical_equiv_od`,
    TRIM(bronce.`spherical_equiv_oi`) AS `spherical_equiv_oi`,
    TRIM(bronce.`dip_total`) AS `dip_total`,
    TRIM(bronce.`lens_recommendation`) AS `lens_recommendation`,
    TRIM(bronce.`observations`) AS `observations`,
    TRY_CAST(NULLIF(TRIM(bronce.`issued_at`), '') AS TIMESTAMP) AS `issued_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    struct(bronce.`id`, bronce.`encounter_id`, bronce.`issued_at`, bronce.`created_at`, bronce.`updated_at`, bronce.`is_active`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.atenciones.encounter_refraction AS bronce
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
    CASE WHEN `encounter_id` IS NULL THEN 'campo_requerido:encounter_id' END,
    CASE WHEN NULLIF(TRIM(_original.`encounter_id`), '') IS NOT NULL AND `encounter_id` IS NULL THEN 'tipo_invalido:encounter_id' END,
    CASE WHEN NULLIF(TRIM(_original.`issued_at`), '') IS NOT NULL AND `issued_at` IS NULL THEN 'tipo_invalido:issued_at' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_encounter_refraction_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_encounter_refraction_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['encounter_refraction'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['encounter_refraction'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_encounter_refraction_detail_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`refraction_id`), '') AS INT) AS `refraction_id`,
    TRIM(bronce.`eye`) AS `eye`,
    TRY_CAST(NULLIF(TRIM(bronce.`sph`), '') AS DECIMAL(5,2)) AS `sph`,
    TRY_CAST(NULLIF(TRIM(bronce.`cyl`), '') AS DECIMAL(5,2)) AS `cyl`,
    TRY_CAST(NULLIF(TRIM(bronce.`axis`), '') AS SMALLINT) AS `axis`,
    TRY_CAST(NULLIF(TRIM(bronce.`add_power`), '') AS DECIMAL(5,2)) AS `add_power`,
    TRY_CAST(NULLIF(TRIM(bronce.`dip`), '') AS DECIMAL(5,2)) AS `dip`,
    TRIM(bronce.`av_far`) AS `av_far`,
    TRIM(bronce.`av_near`) AS `av_near`,
    TRIM(bronce.`prism`) AS `prism`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`refraction_id`, bronce.`sph`, bronce.`cyl`, bronce.`axis`, bronce.`add_power`, bronce.`dip`, bronce.`is_active`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.atenciones.encounter_refraction_detail AS bronce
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
    CASE WHEN `refraction_id` IS NULL THEN 'campo_requerido:refraction_id' END,
    CASE WHEN NULLIF(TRIM(_original.`refraction_id`), '') IS NOT NULL AND `refraction_id` IS NULL THEN 'tipo_invalido:refraction_id' END,
    CASE WHEN `eye` IS NULL THEN 'campo_requerido:eye' END,
    CASE WHEN (NULLIF(TRIM(_original.`sph`), '') IS NOT NULL AND `sph` IS NULL) OR length(regexp_extract(TRIM(_original.`sph`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:sph' END,
    CASE WHEN (NULLIF(TRIM(_original.`cyl`), '') IS NOT NULL AND `cyl` IS NULL) OR length(regexp_extract(TRIM(_original.`cyl`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:cyl' END,
    CASE WHEN NULLIF(TRIM(_original.`axis`), '') IS NOT NULL AND `axis` IS NULL THEN 'tipo_invalido:axis' END,
    CASE WHEN (NULLIF(TRIM(_original.`add_power`), '') IS NOT NULL AND `add_power` IS NULL) OR length(regexp_extract(TRIM(_original.`add_power`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:add_power' END,
    CASE WHEN (NULLIF(TRIM(_original.`dip`), '') IS NOT NULL AND `dip` IS NULL) OR length(regexp_extract(TRIM(_original.`dip`), '[.]([0-9]*[1-9])0*$', 1)) > 2 THEN 'tipo_invalido:dip' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN NOT COALESCE((eye IS NULL OR eye IN ('OD', 'OI')), false) THEN 'ojo_valido' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_encounter_refraction_detail_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_encounter_refraction_detail_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['encounter_refraction_detail'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['encounter_refraction_detail'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_encounter_files_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`clinical_attention_id`), '') AS INT) AS `clinical_attention_id`,
    TRIM(bronce.`file_path`) AS `file_path`,
    TRIM(bronce.`file_name`) AS `file_name`,
    TRIM(bronce.`file_type`) AS `file_type`,
    TRY_CAST(NULLIF(TRIM(bronce.`file_size`), '') AS INT) AS `file_size`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`clinical_attention_id`, bronce.`file_size`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.atenciones.encounter_files AS bronce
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
    CASE WHEN `clinical_attention_id` IS NULL THEN 'campo_requerido:clinical_attention_id' END,
    CASE WHEN NULLIF(TRIM(_original.`clinical_attention_id`), '') IS NOT NULL AND `clinical_attention_id` IS NULL THEN 'tipo_invalido:clinical_attention_id' END,
    CASE WHEN `file_type` IS NULL THEN 'campo_requerido:file_type' END,
    CASE WHEN `file_size` IS NULL THEN 'campo_requerido:file_size' END,
    CASE WHEN NULLIF(TRIM(_original.`file_size`), '') IS NOT NULL AND `file_size` IS NULL THEN 'tipo_invalido:file_size' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN NOT COALESCE((file_size > 0), false) THEN 'tamano_archivo_positivo' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_encounter_files_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_encounter_files_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['encounter_files'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['encounter_files'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_medical_order_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`encounter_id`), '') AS INT) AS `encounter_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`issued_at`), '') AS TIMESTAMP) AS `issued_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    struct(bronce.`id`, bronce.`encounter_id`, bronce.`issued_at`, bronce.`created_at`, bronce.`updated_at`, bronce.`is_active`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.atenciones.medical_order AS bronce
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
    CASE WHEN `encounter_id` IS NULL THEN 'campo_requerido:encounter_id' END,
    CASE WHEN NULLIF(TRIM(_original.`encounter_id`), '') IS NOT NULL AND `encounter_id` IS NULL THEN 'tipo_invalido:encounter_id' END,
    CASE WHEN NULLIF(TRIM(_original.`issued_at`), '') IS NOT NULL AND `issued_at` IS NULL THEN 'tipo_invalido:issued_at' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_medical_order_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_medical_order_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['medical_order'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['medical_order'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_medical_order_detail_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`medical_order_id`), '') AS INT) AS `medical_order_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`service_catalog_id`), '') AS INT) AS `service_catalog_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`medical_order_id`, bronce.`service_catalog_id`, bronce.`is_active`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.atenciones.medical_order_detail AS bronce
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
    CASE WHEN `medical_order_id` IS NULL THEN 'campo_requerido:medical_order_id' END,
    CASE WHEN NULLIF(TRIM(_original.`medical_order_id`), '') IS NOT NULL AND `medical_order_id` IS NULL THEN 'tipo_invalido:medical_order_id' END,
    CASE WHEN `service_catalog_id` IS NULL THEN 'campo_requerido:service_catalog_id' END,
    CASE WHEN NULLIF(TRIM(_original.`service_catalog_id`), '') IS NOT NULL AND `service_catalog_id` IS NULL THEN 'tipo_invalido:service_catalog_id' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_medical_order_detail_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_medical_order_detail_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['medical_order_detail'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['medical_order_detail'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_prescription_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`encounter_id`), '') AS INT) AS `encounter_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`prescription_status_id`), '') AS SMALLINT) AS `prescription_status_id`,
    TRIM(bronce.`general_indications`) AS `general_indications`,
    TRY_CAST(NULLIF(TRIM(bronce.`issued_at`), '') AS TIMESTAMP) AS `issued_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    TRY_CAST(NULLIF(TRIM(bronce.`updated_at`), '') AS TIMESTAMP) AS `updated_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    NULLIF(TRIM(bronce.`updated_by`), '') AS `updated_by`,
    TRIM(bronce.`prescription_number`) AS `prescription_number`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    struct(bronce.`id`, bronce.`encounter_id`, bronce.`prescription_status_id`, bronce.`issued_at`, bronce.`created_at`, bronce.`updated_at`, bronce.`is_active`) AS _original,
    ingest_run_id, _source_file, _rescued_data, change_type
  FROM bronze.atenciones.prescription AS bronce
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
    CASE WHEN `encounter_id` IS NULL THEN 'campo_requerido:encounter_id' END,
    CASE WHEN NULLIF(TRIM(_original.`encounter_id`), '') IS NOT NULL AND `encounter_id` IS NULL THEN 'tipo_invalido:encounter_id' END,
    CASE WHEN `prescription_status_id` IS NULL THEN 'campo_requerido:prescription_status_id' END,
    CASE WHEN NULLIF(TRIM(_original.`prescription_status_id`), '') IS NOT NULL AND `prescription_status_id` IS NULL THEN 'tipo_invalido:prescription_status_id' END,
    CASE WHEN NULLIF(TRIM(_original.`issued_at`), '') IS NOT NULL AND `issued_at` IS NULL THEN 'tipo_invalido:issued_at' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`updated_at`), '') IS NOT NULL AND `updated_at` IS NULL THEN 'tipo_invalido:updated_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN `updated_by` IS NOT NULL AND NOT (lower(`updated_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:updated_by' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END
  ), motivo -> motivo IS NOT NULL) ELSE CAST(array() AS ARRAY<STRING>) END) AS motivos,
  CASE WHEN change_type = 'UPSERT' THEN CAST(array() AS ARRAY<STRING>) ELSE CAST(array() AS ARRAY<STRING>) END AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_prescription_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_prescription_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['prescription'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['prescription'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_prescription_detail_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`id`), '') AS INT) AS `id`,
    TRY_CAST(NULLIF(TRIM(bronce.`prescription_id`), '') AS INT) AS `prescription_id`,
    TRY_CAST(NULLIF(TRIM(bronce.`pharmacy_product_id`), '') AS INT) AS `pharmacy_product_id`,
    TRIM(bronce.`medication_name`) AS `medication_name`,
    TRY_CAST(NULLIF(TRIM(bronce.`quantity`), '') AS INT) AS `quantity`,
    TRY_CAST(NULLIF(TRIM(bronce.`medication_route_id`), '') AS SMALLINT) AS `medication_route_id`,
    TRIM(bronce.`frequency`) AS `frequency`,
    TRIM(bronce.`duration`) AS `duration`,
    TRIM(bronce.`indications`) AS `indications`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_external`), '') AS BOOLEAN) AS `is_external`,
    TRY_CAST(NULLIF(TRIM(bronce.`dispensed_quantity`), '') AS INT) AS `dispensed_quantity`,
    TRY_CAST(NULLIF(TRIM(bronce.`is_active`), '') AS BOOLEAN) AS `is_active`,
    TRY_CAST(NULLIF(TRIM(bronce.`created_at`), '') AS TIMESTAMP) AS `created_at`,
    NULLIF(TRIM(bronce.`created_by`), '') AS `created_by`,
    struct(bronce.`id`, bronce.`prescription_id`, bronce.`pharmacy_product_id`, bronce.`quantity`, bronce.`medication_route_id`, bronce.`is_external`, bronce.`dispensed_quantity`, bronce.`is_active`, bronce.`created_at`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.atenciones.prescription_detail AS bronce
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
    CASE WHEN `prescription_id` IS NULL THEN 'campo_requerido:prescription_id' END,
    CASE WHEN NULLIF(TRIM(_original.`prescription_id`), '') IS NOT NULL AND `prescription_id` IS NULL THEN 'tipo_invalido:prescription_id' END,
    CASE WHEN `pharmacy_product_id` IS NULL THEN 'campo_requerido:pharmacy_product_id' END,
    CASE WHEN NULLIF(TRIM(_original.`pharmacy_product_id`), '') IS NOT NULL AND `pharmacy_product_id` IS NULL THEN 'tipo_invalido:pharmacy_product_id' END,
    CASE WHEN `quantity` IS NULL THEN 'campo_requerido:quantity' END,
    CASE WHEN NULLIF(TRIM(_original.`quantity`), '') IS NOT NULL AND `quantity` IS NULL THEN 'tipo_invalido:quantity' END,
    CASE WHEN NULLIF(TRIM(_original.`medication_route_id`), '') IS NOT NULL AND `medication_route_id` IS NULL THEN 'tipo_invalido:medication_route_id' END,
    CASE WHEN `is_external` IS NULL THEN 'campo_requerido:is_external' END,
    CASE WHEN NULLIF(TRIM(_original.`is_external`), '') IS NOT NULL AND `is_external` IS NULL THEN 'tipo_invalido:is_external' END,
    CASE WHEN `dispensed_quantity` IS NULL THEN 'campo_requerido:dispensed_quantity' END,
    CASE WHEN NULLIF(TRIM(_original.`dispensed_quantity`), '') IS NOT NULL AND `dispensed_quantity` IS NULL THEN 'tipo_invalido:dispensed_quantity' END,
    CASE WHEN `is_active` IS NULL THEN 'campo_requerido:is_active' END,
    CASE WHEN NULLIF(TRIM(_original.`is_active`), '') IS NOT NULL AND `is_active` IS NULL THEN 'tipo_invalido:is_active' END,
    CASE WHEN `created_at` IS NULL THEN 'campo_requerido:created_at' END,
    CASE WHEN NULLIF(TRIM(_original.`created_at`), '') IS NOT NULL AND `created_at` IS NULL THEN 'tipo_invalido:created_at' END,
    CASE WHEN `created_by` IS NOT NULL AND NOT (lower(`created_by`) RLIKE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') THEN 'tipo_invalido:created_by' END,
    CASE WHEN NOT COALESCE((quantity > 0), false) THEN 'cantidad_receta_positiva' END,
    CASE WHEN NOT COALESCE((dispensed_quantity IS NULL OR dispensed_quantity >= 0), false) THEN 'cantidad_dispensada_no_negativa' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  filter(array(
    CASE WHEN NOT COALESCE((quantity IS NULL OR dispensed_quantity IS NULL OR dispensed_quantity <= quantity), false) THEN 'cantidad_dispensada_supera_receta' END
  ), motivo -> motivo IS NOT NULL) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_prescription_detail_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_prescription_detail_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['prescription_detail'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['prescription_detail'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_prescription_status_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`prescription_status_id`), '') AS SMALLINT) AS `prescription_status_id`,
    TRIM(bronce.`prescription_status_name`) AS `prescription_status_name`,
    struct(bronce.`prescription_status_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.atenciones.prescription_status AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `prescription_status_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `prescription_status_id` IS NULL THEN 'clave_requerida:prescription_status_id' END,
    CASE WHEN NULLIF(TRIM(_original.`prescription_status_id`), '') IS NOT NULL AND `prescription_status_id` IS NULL THEN 'tipo_invalido:prescription_status_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `prescription_status_name` IS NULL THEN 'campo_requerido:prescription_status_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_prescription_status_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_prescription_status_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['prescription_status'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['prescription_status'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_diagnosis_rank_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`diagnosis_rank_id`), '') AS SMALLINT) AS `diagnosis_rank_id`,
    TRIM(bronce.`diagnosis_rank_name`) AS `diagnosis_rank_name`,
    struct(bronce.`diagnosis_rank_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.atenciones.diagnosis_rank AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `diagnosis_rank_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `diagnosis_rank_id` IS NULL THEN 'clave_requerida:diagnosis_rank_id' END,
    CASE WHEN NULLIF(TRIM(_original.`diagnosis_rank_id`), '') IS NOT NULL AND `diagnosis_rank_id` IS NULL THEN 'tipo_invalido:diagnosis_rank_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `diagnosis_rank_name` IS NULL THEN 'campo_requerido:diagnosis_rank_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_diagnosis_rank_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_diagnosis_rank_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['diagnosis_rank'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['diagnosis_rank'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_diagnosis_type_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`diagnosis_type_id`), '') AS SMALLINT) AS `diagnosis_type_id`,
    TRIM(bronce.`diagnosis_type_name`) AS `diagnosis_type_name`,
    struct(bronce.`diagnosis_type_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.atenciones.diagnosis_type AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `diagnosis_type_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `diagnosis_type_id` IS NULL THEN 'clave_requerida:diagnosis_type_id' END,
    CASE WHEN NULLIF(TRIM(_original.`diagnosis_type_id`), '') IS NOT NULL AND `diagnosis_type_id` IS NULL THEN 'tipo_invalido:diagnosis_type_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `diagnosis_type_name` IS NULL THEN 'campo_requerido:diagnosis_type_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_diagnosis_type_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_diagnosis_type_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['diagnosis_type'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['diagnosis_type'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_encounter_status_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`encounter_status_id`), '') AS SMALLINT) AS `encounter_status_id`,
    TRIM(bronce.`encounter_status_name`) AS `encounter_status_name`,
    struct(bronce.`encounter_status_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.atenciones.encounter_status AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `encounter_status_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `encounter_status_id` IS NULL THEN 'clave_requerida:encounter_status_id' END,
    CASE WHEN NULLIF(TRIM(_original.`encounter_status_id`), '') IS NOT NULL AND `encounter_status_id` IS NULL THEN 'tipo_invalido:encounter_status_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `encounter_status_name` IS NULL THEN 'campo_requerido:encounter_status_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_encounter_status_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_encounter_status_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['encounter_status'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['encounter_status'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- COMMAND ----------
CREATE TEMPORARY VIEW atenciones_medication_route_calidad AS
WITH tipada AS (
  SELECT
    TRY_CAST(NULLIF(TRIM(bronce.`medication_route_id`), '') AS SMALLINT) AS `medication_route_id`,
    TRIM(bronce.`medication_route_name`) AS `medication_route_name`,
    struct(bronce.`medication_route_id`) AS _original,
    ingest_run_id, _source_file, _rescued_data
  FROM bronze.atenciones.medication_route AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, `medication_route_id`) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data, _original, _duplicados),
  concat(filter(array(
    CASE WHEN _rescued_data IS NOT NULL THEN 'datos_rescatados' END,
    CASE WHEN _duplicados > 1 THEN 'clave_duplicada_en_lote' END,
    CASE WHEN `medication_route_id` IS NULL THEN 'clave_requerida:medication_route_id' END,
    CASE WHEN NULLIF(TRIM(_original.`medication_route_id`), '') IS NOT NULL AND `medication_route_id` IS NULL THEN 'tipo_invalido:medication_route_id' END
  ), motivo -> motivo IS NOT NULL), filter(array(
    CASE WHEN `medication_route_name` IS NULL THEN 'campo_requerido:medication_route_name' END
  ), motivo -> motivo IS NOT NULL)) AS motivos,
  CAST(array() AS ARRAY<STRING>) AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW atenciones_medication_route_fotos AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM atenciones_medication_route_calidad
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['medication_route'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['medication_route'].rows AS completo
FROM atenciones_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);
