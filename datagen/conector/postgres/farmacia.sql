BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'UTC';
SET LOCAL statement_timeout = '15s';
SELECT json_build_object('snapshot_at', to_char(transaction_timestamp(), 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));

SELECT json_build_object('table', 'frame_contract', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "branch_id",
    "contract_number",
    "issue_date",
    "affiliation_id",
    "document_type_id",
    "document_number",
    "patient_name",
    "patient_age",
    "phone",
    "product_plan_id",
    "total"::text AS "total",
    "advance_payment"::text AS "advance_payment",
    "height_type",
    "delivery_date",
    "delivery_time",
    "observations",
    "is_active",
    "created_at",
    "created_by",
    "updated_at",
    "updated_by",
    "discount"::text AS "discount",
    "discount_user_id",
    "balance"::text AS "balance"
  FROM sgh."frame_contract"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'frame_contract_detail', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "frame_contract_id",
    "item",
    "product_id",
    "quantity",
    "price"::text AS "price",
    "total"::text AS "total"
  FROM sgh."frame_contract_detail"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_dispensation_pre_sale', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "pre_sale_code",
    "sale_type_id",
    "prescription_type_id",
    "pre_sale_status_id",
    "pharmacy_id",
    "affiliation_id",
    "account_number",
    "external_full_name",
    "external_document",
    "product_plan_id",
    "prescriber_id",
    "prescription_date",
    "total"::text AS "total",
    "reference_sale_id",
    "observations",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "frame_contract_id"
  FROM sgh."pharmacy_dispensation_pre_sale"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_dispensation_pre_sale_detail', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "pre_sale_id",
    "item",
    "product_id",
    "quantity",
    "price"::text AS "price",
    "total"::text AS "total",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."pharmacy_dispensation_pre_sale_detail"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_dispensation_prescription_type', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name"
  FROM sgh."pharmacy_dispensation_prescription_type"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_dispensation_sale', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "sale_code",
    "sale_type_id",
    "prescription_type_id",
    "sale_status_id",
    "pre_sale_id",
    "pharmacy_id",
    "affiliation_id",
    "account_number",
    "external_full_name",
    "external_document",
    "product_plan_id",
    "prescriber_id",
    "prescription_date",
    "total"::text AS "total",
    "reference_movement_id",
    "reference_voucher_id",
    "observations",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."pharmacy_dispensation_sale"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_dispensation_sale_detail', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "sale_id",
    "item",
    "product_id",
    "quantity",
    "price"::text AS "price",
    "total"::text AS "total",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."pharmacy_dispensation_sale_detail"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_dispensation_sale_status', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name"
  FROM sgh."pharmacy_dispensation_sale_status"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_dispensation_sale_type', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name"
  FROM sgh."pharmacy_dispensation_sale_type"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_product', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "code",
    "commercial_code",
    "name",
    "commercial_name",
    "product_type_id",
    "purchase_price"::text AS "purchase_price",
    "minimum_stock",
    "denomination",
    "concentration",
    "presentation",
    "pharmaceutical_form",
    "cost_center_id",
    "budget_item_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."pharmacy_product"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_product_plan', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "product_id",
    "product_plan_id",
    "unit_price"::text AS "unit_price",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."pharmacy_product_plan"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_product_type', 'row', row_to_json(source))
FROM (
  SELECT
    "product_type_id",
    "product_type_name"
  FROM sgh."pharmacy_product_type"
  ORDER BY "product_type_id"
) AS source;

SELECT json_build_object('table', 'pharmacy_warehouse', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "local_type_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "branch_id"
  FROM sgh."pharmacy_warehouse"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_warehouse_concept_type', 'row', row_to_json(source))
FROM (
  SELECT
    "concept_type_id",
    "concept_type_name"
  FROM sgh."pharmacy_warehouse_concept_type"
  ORDER BY "concept_type_id"
) AS source;

SELECT json_build_object('table', 'pharmacy_warehouse_document_type', 'row', row_to_json(source))
FROM (
  SELECT
    "document_type_id",
    "document_type_name"
  FROM sgh."pharmacy_warehouse_document_type"
  ORDER BY "document_type_id"
) AS source;

SELECT json_build_object('table', 'pharmacy_warehouse_movement', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "movement_number",
    "movement_type",
    "origin_id",
    "destination_id",
    "concept_type_id",
    "document_type_id",
    "document_number",
    "purchase_type_id",
    "origin_document_type_id",
    "origin_document_number",
    "process_type_id",
    "process_number",
    "ruc",
    "business_name",
    "address",
    "observations",
    "is_warehouse",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "total"::text AS "total",
    "reference_movement_id"
  FROM sgh."pharmacy_warehouse_movement"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_warehouse_movement_detail', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "movement_id",
    "pharmacy_product_id",
    "code",
    "commercial_code",
    "quantity",
    "price"::text AS "price",
    "total"::text AS "total",
    "expiration_date",
    "lot",
    "sanitary_registry",
    "presentation",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."pharmacy_warehouse_movement_detail"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_warehouse_stock', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "pharmacy_warehouse_id",
    "product_id",
    "quantity",
    "price"::text AS "price",
    "updated_at"
  FROM sgh."pharmacy_warehouse_stock"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'pharmacy_warehouse_stock_detail', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "pharmacy_warehouse_id",
    "product_id",
    "quantity",
    "lot",
    "expiration_date",
    "price"::text AS "price",
    "sanitary_registry",
    "updated_at"
  FROM sgh."pharmacy_warehouse_stock_detail"
  ORDER BY "id"
) AS source;

COMMIT;
