BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'UTC';
SET LOCAL statement_timeout = '15s';
SELECT json_build_object('snapshot_at', to_char(transaction_timestamp(), 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));

SELECT json_build_object('table', 'affiliations', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "history_number",
    "affiliation_date",
    "status",
    "document_type_id",
    "document",
    "paternal_last_name",
    "maternal_last_name",
    "first_name",
    "second_name",
    "sex_id",
    "religion_id",
    "language_id",
    "ethnicity_id",
    "birth_date",
    "civil_status_id",
    "education_level_id",
    "occupation_id",
    "email",
    "phone",
    "relative_document_type_id",
    "relative_document",
    "relative_paternal_last_name",
    "relative_maternal_last_name",
    "relative_first_name",
    "relative_second_name",
    "country_id",
    "department_id",
    "province_id",
    "district_id",
    "address",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."affiliations"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'country', 'row', row_to_json(source))
FROM (
  SELECT
    "country_id",
    "country_abbreviation",
    "country_name"
  FROM sgh."country"
  ORDER BY "country_id"
) AS source;

SELECT json_build_object('table', 'departments', 'row', row_to_json(source))
FROM (
  SELECT
    "department_id",
    "department_name"
  FROM sgh."departments"
  ORDER BY "department_id"
) AS source;

SELECT json_build_object('table', 'district', 'row', row_to_json(source))
FROM (
  SELECT
    "district_id",
    "district_name",
    "province_id"
  FROM sgh."district"
  ORDER BY "district_id"
) AS source;

SELECT json_build_object('table', 'document_type', 'row', row_to_json(source))
FROM (
  SELECT
    "document_type_id",
    "document_type_abbreviation",
    "document_type_name",
    "length"
  FROM sgh."document_type"
  ORDER BY "document_type_id"
) AS source;

SELECT json_build_object('table', 'ethnicity', 'row', row_to_json(source))
FROM (
  SELECT
    "ethnicity_id",
    "ethnicity_name"
  FROM sgh."ethnicity"
  ORDER BY "ethnicity_id"
) AS source;

SELECT json_build_object('table', 'instruction_level', 'row', row_to_json(source))
FROM (
  SELECT
    "education_level_id",
    "education_level_name"
  FROM sgh."instruction_level"
  ORDER BY "education_level_id"
) AS source;

SELECT json_build_object('table', 'language', 'row', row_to_json(source))
FROM (
  SELECT
    "language_id",
    "language_code",
    "language_name"
  FROM sgh."language"
  ORDER BY "language_id"
) AS source;

SELECT json_build_object('table', 'marital_status', 'row', row_to_json(source))
FROM (
  SELECT
    "marital_status_id",
    "marital_status_name"
  FROM sgh."marital_status"
  ORDER BY "marital_status_id"
) AS source;

SELECT json_build_object('table', 'occupation', 'row', row_to_json(source))
FROM (
  SELECT
    "occupation_id",
    "occupation_name"
  FROM sgh."occupation"
  ORDER BY "occupation_id"
) AS source;

SELECT json_build_object('table', 'province', 'row', row_to_json(source))
FROM (
  SELECT
    "province_id",
    "province_name",
    "department_id"
  FROM sgh."province"
  ORDER BY "province_id"
) AS source;

SELECT json_build_object('table', 'religion', 'row', row_to_json(source))
FROM (
  SELECT
    "religion_id",
    "religion_name"
  FROM sgh."religion"
  ORDER BY "religion_id"
) AS source;

SELECT json_build_object('table', 'sex', 'row', row_to_json(source))
FROM (
  SELECT
    "sex_id",
    "sex_name"
  FROM sgh."sex"
  ORDER BY "sex_id"
) AS source;

COMMIT;
