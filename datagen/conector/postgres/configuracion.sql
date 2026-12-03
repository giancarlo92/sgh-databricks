BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'UTC';
SET LOCAL statement_timeout = '15s';
SELECT json_build_object('snapshot_at', to_char(transaction_timestamp(), 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));

SELECT json_build_object('table', 'branch', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "address",
    "is_active",
    "created_at",
    "phone",
    "phone_alt",
    "email",
    "city",
    "region",
    "country",
    "letterhead_line",
    "sort_order",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."branch"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'cie10_catalog', 'row', row_to_json(source))
FROM (
  SELECT
    "code",
    "description",
    "is_active",
    "description_normalized"
  FROM sgh."cie10_catalog"
  ORDER BY "code"
) AS source;

SELECT json_build_object('table', 'cie10_clinical_ophthalmological', 'row', row_to_json(source))
FROM (
  SELECT
    "code",
    "description",
    "is_active",
    "description_normalized"
  FROM sgh."cie10_clinical_ophthalmological"
  ORDER BY "code"
) AS source;

SELECT json_build_object('table', 'clinical_departments', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "code",
    "name",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."clinical_departments"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'clinical_offices', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "code",
    "name",
    "clinical_specialty_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "service_catalog_id",
    "clinical_office_group_id"
  FROM sgh."clinical_offices"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'clinical_shifts', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "clinical_department_id",
    "code",
    "name",
    "start_time",
    "end_time",
    "description",
    "period_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."clinical_shifts"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'clinical_specialties', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "clinical_department_id",
    "avg_attention_time",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."clinical_specialties"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'cost_center', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."cost_center"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'financing_source_rates', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "financing_source_id",
    "product_plan_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."financing_source_rates"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'financing_sources', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."financing_sources"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'procedure_catalog', 'row', row_to_json(source))
FROM (
  SELECT
    "code",
    "description",
    "is_active",
    "description_normalized"
  FROM sgh."procedure_catalog"
  ORDER BY "code"
) AS source;

SELECT json_build_object('table', 'product_plan', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "payment_type_id",
    "voucher_type_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."product_plan"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'service_catalog', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "code",
    "name",
    "cost_center_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "is_surgical_procedure"
  FROM sgh."service_catalog"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'service_catalog_product_plan', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "service_catalog_id",
    "product_plan_id",
    "price"::text AS "price",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."service_catalog_product_plan"
  ORDER BY "id"
) AS source;

COMMIT;
