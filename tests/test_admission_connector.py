import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import Mock, patch

import admission
from transport import RetryableError, encode_json

COLUMNS = {table["table"]: table["columns"] for table in admission.CONTRACT["tables"]}


def pg_affiliation(identifier, status=True):
    row = dict.fromkeys(COLUMNS["affiliations"])
    row.update(
        id=identifier, status=status, is_active=True, updated_at="2026-11-23",
        document="40123456", first_name="Ana", paternal_last_name="Luna",
    )
    return {"table": "affiliations", "row": row}


def snapshot(*rows):
    return [{"snapshot_at": "2026-11-23T22:30:00.000001Z"}, *rows]


class FakeVolume:
    def __init__(self):
        self.files = {}
        self.drop_ack = None

    def request(self, method, kind, path):
        assert method == "GET" and kind == "files"
        return self.files[path]

    def create_same_file(self, path, content):
        if path in self.files:
            if self.files[path] != content:
                raise ValueError("Incompatible write")
            return True
        self.files[path] = content
        if path == self.drop_ack:
            self.drop_ack = None
            raise RetryableError("Lost upload acknowledgement")
        return False


class AdmissionBatches(unittest.TestCase):
    def test_affiliations_travel_complete_with_their_real_key(self):
        first = admission.build_snapshot(
            snapshot(pg_affiliation(100)),
            {"bundle": "admision", "run_id": "10", "base_run_id": None}, {}, None,
        )
        row = first["tables"]["affiliations"][0]
        self.assertEqual(row["id"], 100)
        self.assertEqual(row["document"], "40123456")
        self.assertEqual(row["first_name"], "Ana")
        self.assertEqual(set(row) - {"change_type"}, set(COLUMNS["affiliations"]))

    def test_missing_source_columns_are_rejected(self):
        row = pg_affiliation(100)["row"]
        del row["document"]
        with self.assertRaisesRegex(ValueError, "Incomplete source projection"):
            admission.build_snapshot(
                snapshot({"table": "affiliations", "row": row}),
                {"bundle": "admision", "run_id": "10", "base_run_id": None}, {}, None,
            )

    def test_delta_compares_full_rows_and_detects_deletes(self):
        first = admission.build_snapshot(
            snapshot(pg_affiliation(100), pg_affiliation(200)),
            {"bundle": "admision", "run_id": "10", "base_run_id": None}, {}, None,
        )
        second = admission.build_snapshot(
            snapshot(pg_affiliation(100, False), pg_affiliation(300)),
            {"bundle": "admision", "run_id": "11", "base_run_id": "10"}, first["fingerprints"], None,
        )
        delta = {row["id"]: row for row in second["tables"]["affiliations"]}
        self.assertEqual(delta[100]["status"], False)
        self.assertEqual(delta["200"], {"id": "200", "change_type": "DELETE"})
        self.assertEqual(len(delta), 3)

    def test_retry_keeps_one_file_per_table_and_the_same_snapshot(self):
        volume = FakeVolume()
        order = {"bundle": "admision", "run_id": "20", "base_run_id": None}
        volume.files["docker/requests/20.json"] = encode_json(order)
        volume.drop_ack = "affiliations/20.jsonl"
        reader = Mock(return_value=snapshot(pg_affiliation(100)))
        with tempfile.TemporaryDirectory() as directory, patch("transport.time.sleep"):
            state = Path(directory)
            admission.load_snapshot(volume, state / "20.json", order, "docker/", reader, None)
            admission.process(volume, state, "20", "docker/", reader, None)
        receipt = json.loads(volume.files["docker/results/20.json"])
        self.assertEqual(set(receipt["tables"]), set(admission.TABLE_KEYS))
        self.assertEqual(receipt["tables"]["affiliations"]["upload_attempts"], 2)
        self.assertEqual(receipt["tables"]["affiliations"]["rows"], 1)
        self.assertEqual(len([file for file in volume.files if file.endswith("/20.jsonl")]), 13)
        self.assertEqual(volume.files["affiliations/20.jsonl"].count(b"\n"), 1)
        reader.assert_called_once()


if __name__ == "__main__":
    unittest.main()
