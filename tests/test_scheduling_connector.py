import unittest

import scheduling

COLUMNS = {table["table"]: table["columns"] for table in scheduling.CONTRACT["tables"]}


def source_row(table, **values):
    row = dict.fromkeys(COLUMNS[table])
    row.update(values)
    return {"table": table, "row": row}


def capture(*rows):
    return [{"snapshot_at": "2026-11-23T23:30:00.000000Z"}, *rows]


class SchedulingBatches(unittest.TestCase):
    def test_appointments_keep_patient_physician_and_free_text(self):
        physician = "11111111-2222-3333-4444-555555555555"
        appointment = source_row("appointments", id=52, affiliation_id=87, no_show_reason="Viaje")
        block = source_row("physician_schedule_blocks", id=7, physician_user_id=physician)
        self.assertEqual(scheduling.BATCH.project_row("appointments", appointment["row"], None)["affiliation_id"], 87)
        self.assertEqual(scheduling.BATCH.project_row("appointments", appointment["row"], None)["no_show_reason"], "Viaje")
        self.assertEqual(
            scheduling.BATCH.project_row("physician_schedule_blocks", block["row"], None)["physician_user_id"], physician)

    def test_all_three_incremental_tables_record_deletes_and_keep_catalogs(self):
        batch = scheduling.BATCH
        ids = {table: str(index) for index, table in enumerate(scheduling.INCREMENTAL, start=1)}
        before = batch.build_snapshot(
            capture(
                *(source_row(table, id=int(identity)) for table, identity in ids.items()),
                source_row("appointment_status", id=4, code="RESERVADA"),
            ),
            {"bundle": batch.name, "run_id": "1", "base_run_id": None}, {}, None,
        )
        after = batch.build_snapshot(
            capture(source_row("appointment_status", id=4, code="RESERVADA")),
            {"bundle": batch.name, "run_id": "2", "base_run_id": "1"}, before["fingerprints"], None,
        )
        for table, identity in ids.items():
            self.assertEqual(after["tables"][table], [{"id": identity, "change_type": "DELETE"}])
        self.assertEqual(len(after["tables"]), 6)
        self.assertEqual(len(after["tables"]["appointment_status"]), 1)


if __name__ == "__main__":
    unittest.main()
