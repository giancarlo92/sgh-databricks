BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'UTC';
SET LOCAL statement_timeout = '15s';
SELECT json_build_object('snapshot_at', to_char(transaction_timestamp(), 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));

SELECT json_build_object('table', 'appointment_reschedules', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "appointment_id",
    "account_number",
    "old_appointment_date",
    "new_appointment_date",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by"
  FROM sgh."appointment_reschedules"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'appointment_status', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "code",
    "name",
    "is_active"
  FROM sgh."appointment_status"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'appointments', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "affiliation_id",
    "physician_schedule_block_id",
    "appointment_date",
    "start_time",
    "end_time",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "appointment_status_id",
    "no_show_reason"
  FROM sgh."appointments"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'physician_schedule_blocks', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "physician_user_id",
    "schedule_date",
    "start_time",
    "end_time",
    "clinical_shift_id",
    "clinical_specialty_id",
    "clinical_office_id",
    "is_active",
    "created_at",
    "updated_at",
    "created_by",
    "updated_by",
    "branch_id"
  FROM sgh."physician_schedule_blocks"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'recurring_fixed_holidays', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "month",
    "day",
    "name"
  FROM sgh."recurring_fixed_holidays"
  ORDER BY "id"
) AS source;

SELECT json_build_object('table', 'specific_year_holidays', 'row', row_to_json(source))
FROM (
  SELECT
    "id",
    "date",
    "name",
    "type"
  FROM sgh."specific_year_holidays"
  ORDER BY "id"
) AS source;

COMMIT;
