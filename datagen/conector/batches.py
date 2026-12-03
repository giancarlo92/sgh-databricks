"""Immutable batch processing for SGH modules."""

import hashlib
import json
import logging
from pathlib import Path
import re

from transport import FilesError, encode_json, retry, write_atomic


LOG = logging.getLogger("sgh-connector")
RUN_ID = re.compile(r"[0-9]+")
CAPTURED_AT = re.compile(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{6}Z")


class Batch:
    def __init__(self, name, keys, incremental, project_row, flat_baseline=None):
        self.name = name
        self.keys = keys
        self.incremental = incremental
        self.project_row = project_row
        self.flat_baseline = flat_baseline

    def validate_order(self, order, run_id):
        if not isinstance(order, dict) or set(order) != {"bundle", "run_id", "base_run_id"}:
            raise ValueError("Invalid SGH order")
        if order["bundle"] != self.name or order["run_id"] != run_id:
            raise ValueError("SGH order does not match the module and run")
        base = order["base_run_id"]
        if base is not None and (not isinstance(base, str) or not RUN_ID.fullmatch(base) or base == run_id):
            raise ValueError("Invalid SGH baseline")

    def build_snapshot(self, records, order, baseline, secret):
        if not records or not CAPTURED_AT.fullmatch(records[0].get("snapshot_at", "")):
            raise ValueError("The source omitted the PostgreSQL snapshot time")

        tables = {table: {} for table in self.keys}
        for record in records[1:]:
            table = record.get("table")
            if table not in self.keys or not isinstance(record.get("row"), dict):
                raise ValueError("Unexpected record in SGH snapshot")
            row = self.project_row(table, record["row"], secret)
            fields = self.keys[table]
            if isinstance(fields, str):
                if row.get(fields) is None:
                    raise ValueError(f"Missing key in {table}")
                key = str(row[fields])
            else:
                values = [row.get(field) for field in fields]
                if None in values:
                    raise ValueError(f"Missing key in {table}")
                key = encode_json(values).decode("utf-8")
            if key in tables[table]:
                raise ValueError(f"Duplicated key in {table}")
            tables[table][key] = row

        previous = {self.flat_baseline: baseline} if self.flat_baseline else baseline
        fingerprints = {}
        output = {}
        for table, current in tables.items():
            if table not in self.incremental:
                output[table] = list(current.values())
                continue

            old = previous.get(table, {})
            if not isinstance(old, dict):
                raise ValueError(f"Invalid SGH fingerprints for {table}")
            keys = {key: hashlib.sha256(encode_json(row)).hexdigest() for key, row in current.items()}
            changes = [
                {**row, "change_type": "UPSERT"}
                for key, row in current.items()
                if old.get(key) != keys[key]
            ]
            changes.extend(
                self.delete_row(table, key)
                for key in sorted(old.keys() - current.keys())
            )
            fingerprints[table] = keys
            output[table] = changes

        return {
            "order": order,
            "snapshot_at": records[0]["snapshot_at"],
            "tables": output,
            "fingerprints": fingerprints[self.flat_baseline] if self.flat_baseline else fingerprints,
        }

    def delete_row(self, table, key):
        fields = self.keys[table]
        identifiers = {fields: key} if isinstance(fields, str) else dict(zip(fields, json.loads(key), strict=True))
        return {**identifiers, "change_type": "DELETE"}

    def load_snapshot(self, volume, spool, order, prefix, reader, secret):
        if spool.exists():
            saved = json.loads(spool.read_bytes())
            if saved["order"] != order:
                raise ValueError("SGH order changed after staging")
            return saved

        baseline = {}
        if order["base_run_id"] is not None:
            path = f"{prefix}fingerprints/{order['base_run_id']}.json"
            baseline_bytes, _ = retry(lambda: volume.request("GET", "files", path), f"read {self.name} baseline")
            baseline = json.loads(baseline_bytes)
            if not isinstance(baseline, dict):
                raise ValueError("Invalid SGH fingerprints")

        records, _ = retry(reader, f"read PostgreSQL snapshot for {self.name}")
        saved = self.build_snapshot(records, order, baseline, secret)
        write_atomic(spool, encode_json(saved))
        return saved

    def upload_snapshot(self, volume, prefix, run_id, staged):
        tables = {}
        for table, rows in staged["tables"].items():
            data = b"".join(encode_json({**row, "ingest_run_id": run_id}) + b"\n" for row in rows)
            path = f"{table}/{run_id}.jsonl"
            _, attempts = retry(lambda: volume.create_same_file(path, data), f"upload {table} run {run_id}")
            tables[table] = {
                "path": path,
                "rows": len(rows),
                "sha256": hashlib.sha256(data).hexdigest(),
                "upload_attempts": attempts,
            }

        fingerprints = staged["fingerprints"]
        fingerprint_path = f"{prefix}fingerprints/{run_id}.json"
        retry(
            lambda: volume.create_same_file(fingerprint_path, encode_json(fingerprints)),
            f"write {self.name} fingerprints run {run_id}",
        )
        receipt = {
            "status": "succeeded",
            "bundle": self.name,
            "run_id": run_id,
            "base_run_id": staged["order"]["base_run_id"],
            "snapshot_at": staged["snapshot_at"],
            "tables": tables,
        }
        if self.flat_baseline:
            receipt[f"{self.flat_baseline}_in_source"] = len(fingerprints)
        else:
            receipt["source_rows"] = {
                table: len(fingerprints[table]) if table in self.incremental else result["rows"]
                for table, result in tables.items()
            }
        return receipt

    def process(self, volume, state, run_id, prefix, reader, secret):
        spool = Path(state) / f"{run_id}.json"
        try:
            request_path = f"{prefix}requests/{run_id}.json"
            raw, _ = retry(lambda: volume.request("GET", "files", request_path), f"read {self.name} order")
            order = json.loads(raw)
            self.validate_order(order, run_id)
            staged = self.load_snapshot(volume, spool, order, prefix, reader, secret)
            receipt = self.upload_snapshot(volume, prefix, run_id, staged)
        except (FilesError, ValueError) as exc:
            receipt = {"status": "failed", "bundle": self.name, "run_id": run_id, "error": str(exc)[:350]}

        receipt_path = f"{prefix}results/{run_id}.json"
        retry(lambda: volume.create_same_file(receipt_path, encode_json(receipt)), f"write {self.name} confirmation")
        if receipt["status"] == "succeeded":
            spool.unlink(missing_ok=True)
        LOG.info("Module %s run %s finished with %s", self.name, run_id, receipt["status"])
