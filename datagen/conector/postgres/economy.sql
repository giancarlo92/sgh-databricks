BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'UTC';
SET LOCAL statement_timeout = '15s';
SELECT json_build_object('snapshot_at', to_char(transaction_timestamp(), 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));

SELECT json_build_object('table', 'cash_in_out', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "commission_agent_id",
    "total"::text AS "total",
    "cash_register_id",
    "cash_register_management_id",
    "observations",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "in_out_type_id"
  FROM sgh."cash_in_out"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'cash_in_out_detail', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "cash_in_out_id",
    "concept_id",
    "quantity",
    "unit_price"::text AS "unit_price",
    "total"::text AS "total",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."cash_in_out_detail"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'cash_register', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "code",
    "name",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "branch_id"
  FROM sgh."cash_register"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'cash_register_management', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "cash_register_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."cash_register_management"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'cash_in_out_concept', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "code",
    "name",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "in_out_type_id"
  FROM sgh."cash_in_out_concept"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'payment_plan_installments', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "payment_voucher_id",
    "installment_number",
    "installment_amount"::text AS "installment_amount",
    "due_date",
    "payment_date",
    "payment_status_type_id",
    "payment_type_id",
    "observations",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "serie_number",
    "voucher_number",
    "voucher_code",
    "cash_register_id",
    "cash_register_management_id"
  FROM sgh."payment_plan_installments"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'payment_status_type', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."payment_status_type"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'payment_type', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "icon"
  FROM sgh."payment_type"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'payment_voucher', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "voucher_type_id",
    "serie_number",
    "voucher_number",
    "voucher_code",
    "cash_register_id",
    "cash_register_management_id",
    "issue_date",
    "affiliation_id",
    "buyer_id",
    "sub_total"::text AS "sub_total",
    "tax"::text AS "tax",
    "discount"::text AS "discount",
    "total"::text AS "total",
    "discount_user_id",
    "original_total"::text AS "original_total",
    "observations",
    "payment_type_id",
    "installment_count",
    "payment_modality_type_id",
    "fractionation_modality_type_id",
    "product_plan_id",
    "voucher_status_type_id",
    "pharmacy_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "account_number",
    "patient_or_buyer_full_name",
    "external_buyer_full_name",
    "pay_by_external_buyer",
    "external_buyer_document",
    "voucher_origin_type_id"
  FROM sgh."payment_voucher"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'payment_voucher_cancellation', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "payment_voucher_id",
    "is_past_date",
    "authorized_by",
    "reason",
    "products_returned",
    "cancelled_at",
    "cancelled_by"
  FROM sgh."payment_voucher_cancellation"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'payment_voucher_detail', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "payment_voucher_id",
    "service_catalog_id",
    "quantity",
    "unit_price"::text AS "unit_price",
    "total"::text AS "total",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."payment_voucher_detail"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'payment_voucher_payment', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "payment_voucher_id",
    "installment_id",
    "payment_type_id",
    "amount"::text AS "amount",
    "transaction_number",
    "item",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."payment_voucher_payment"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'voucher_status_type', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."voucher_status_type"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'voucher_type', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."voucher_type"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'credit_note', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "voucher_type_id",
    "serie_number",
    "credit_note_number",
    "credit_note_code",
    "payment_voucher_id",
    "partial_return_id",
    "cash_register_id",
    "cash_register_management_id",
    "reason_code",
    "sub_total"::text AS "sub_total",
    "discount"::text AS "discount",
    "total"::text AS "total",
    "rounding"::text AS "rounding",
    "delivered_amount"::text AS "delivered_amount",
    "payment_type_id",
    "transaction_number",
    "authorized_by",
    "is_active",
    "created_at",
    "created_by"
  FROM sgh."credit_note"
  ORDER BY "id"
) AS source;

COMMIT;
