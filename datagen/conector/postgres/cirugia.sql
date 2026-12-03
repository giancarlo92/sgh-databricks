BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'UTC';
SET LOCAL statement_timeout = '15s';
SELECT json_build_object('snapshot_at', to_char(transaction_timestamp(), 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));

SELECT json_build_object('table', 'anesthesia_type', 'row', row_to_json(source))
FROM (
  SELECT
    "anesthesia_type_id",
    "anesthesia_type_name"
  FROM sgh."anesthesia_type"
  ORDER BY "anesthesia_type_id"
) AS source;

SELECT json_build_object('table', 'operating_room', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "branch_id",
    "code",
    "name",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."operating_room"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_destination', 'row', row_to_json(source))
FROM (
  SELECT
    "surgery_destination_id",
    "surgery_destination_name"
  FROM sgh."surgery_destination"
  ORDER BY "surgery_destination_id"
) AS source;

SELECT json_build_object('table', 'surgery_monitoring_type', 'row', row_to_json(source))
FROM (
  SELECT
    "monitoring_type_id",
    "monitoring_type_name"
  FROM sgh."surgery_monitoring_type"
  ORDER BY "monitoring_type_id"
) AS source;

SELECT json_build_object('table', 'surgery_record', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "surgery_record_number",
    "surgery_schedule_id",
    "surgery_date",
    "start_time",
    "end_time",
    "operating_room_id",
    "anesthesia_type_id",
    "surgery_destination_id",
    "is_reoperation",
    "safe_surgery_checked",
    "surgical_procedure",
    "complications",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."surgery_record"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_record_eye', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "surgery_record_id",
    "eye",
    "created_at",
    "created_by"
  FROM sgh."surgery_record_eye"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_record_eye_diagnosis', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "surgery_record_eye_id",
    "diagnosis_code",
    "item",
    "created_at",
    "created_by"
  FROM sgh."surgery_record_eye_diagnosis"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_record_eye_procedure', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "surgery_record_eye_id",
    "service_catalog_id",
    "item",
    "created_at",
    "created_by"
  FROM sgh."surgery_record_eye_procedure"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_record_team', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "surgery_record_id",
    "surgery_team_role_id",
    "user_id",
    "created_at",
    "created_by"
  FROM sgh."surgery_record_team"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_schedule', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "appointment_id",
    "account_number",
    "affiliation_id",
    "branch_id",
    "anesthesia_type_id",
    "surgery_type_id",
    "monitoring_type_id",
    "operating_room_id",
    "surgery_shift_id",
    "surgeon_id",
    "observations",
    "surgery_status_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."surgery_schedule"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_schedule_eye', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "surgery_schedule_id",
    "eye",
    "diagnosis_code",
    "created_at",
    "created_by"
  FROM sgh."surgery_schedule_eye"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_schedule_eye_procedure', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "surgery_schedule_eye_id",
    "service_catalog_id",
    "item",
    "created_at",
    "created_by"
  FROM sgh."surgery_schedule_eye_procedure"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_shift', 'row', row_to_json(source))
FROM (
  SELECT
    "surgery_shift_id",
    "surgery_shift_name"
  FROM sgh."surgery_shift"
  ORDER BY "surgery_shift_id"
) AS source;

SELECT json_build_object('table', 'surgery_suspension', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "surgery_schedule_id",
    "indicated_by",
    "observations",
    "suspended_at",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "suspension_number"
  FROM sgh."surgery_suspension"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_suspension_detail', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "suspension_id",
    "suspension_reason_id",
    "group_id"
  FROM sgh."surgery_suspension_detail"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_suspension_group', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "name",
    "position",
    "is_active"
  FROM sgh."surgery_suspension_group"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_suspension_reason', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "group_id",
    "name",
    "position",
    "is_active"
  FROM sgh."surgery_suspension_reason"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'surgery_team_role', 'row', row_to_json(source))
FROM (
  SELECT
    "surgery_team_role_id",
    "surgery_team_role_name",
    "is_required",
    "position"
  FROM sgh."surgery_team_role"
  ORDER BY "surgery_team_role_id"
) AS source;

SELECT json_build_object('table', 'surgery_type', 'row', row_to_json(source))
FROM (
  SELECT
    "surgery_type_id",
    "surgery_type_name"
  FROM sgh."surgery_type"
  ORDER BY "surgery_type_id"
) AS source;

COMMIT;
