BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'UTC';
SET LOCAL statement_timeout = '15s';
SELECT json_build_object('snapshot_at', to_char(transaction_timestamp(), 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));

SELECT json_build_object('table', 'profession', 'row', row_to_json(source))
FROM (
  SELECT
    "profession_id",
    "profession_name",
    "college_id"
  FROM sgh."profession"
  ORDER BY "profession_id"
) AS source;

SELECT json_build_object('table', 'professional_college', 'row', row_to_json(source))
FROM (
  SELECT
    "college_id",
    "college_name"
  FROM sgh."professional_college"
  ORDER BY "college_id"
) AS source;

SELECT json_build_object('table', 'roles', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "description",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."roles"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'user_clinical_specialties', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "user_id",
    "clinical_specialty_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."user_clinical_specialties"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'user_details', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "last_name",
    "phone",
    "rol_id",
    "birthdate",
    "profession_id",
    "updated_at",
    "is_active",
    "cmp",
    "rne",
    "college_id",
    "document_type_id",
    "document",
    "birth_date",
    "department_id",
    "province_id",
    "district_id",
    "address",
    "signature_name",
    "sex_id"
  FROM sgh."user_details"
  ORDER BY "id"
) AS source;

COMMIT;
