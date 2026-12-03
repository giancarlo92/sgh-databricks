"""Build SGH batches from the generated source contracts.

Each contract lists every column of the migrated tables. Rows pass through unchanged:
no pseudonyms and no dropped columns. Masking happens later, in Databricks.
"""

import json
from pathlib import Path

from batches import Batch

CONTRACTS = Path(__file__).with_name("contracts")


def project_row(tables, table, row, secret=None):
    contract = tables[table]
    columns = contract["columns"]
    missing = [column for column in columns if column not in row]
    if missing:
        raise ValueError(f"Incomplete source projection for {table}: {', '.join(missing[:5])}")

    projected = {column: row[column] for column in columns}
    for column in contract["decimalColumns"]:
        if projected[column] is not None and not isinstance(projected[column], str):
            raise ValueError(f"The decimal {table}.{column} must arrive as text")
    return projected


def contract_batch(contract, name=None, flat_baseline=None):
    tables = {entry["table"]: entry for entry in contract["tables"]}
    keys = {
        table: entry["keys"][0] if len(entry["keys"]) == 1 else tuple(entry["keys"])
        for table, entry in tables.items()
    }
    incremental = {table for table, entry in tables.items() if entry["mode"] == "delta"}
    return Batch(
        name or contract["module"], keys, incremental,
        lambda table, row, secret, tables=tables: project_row(tables, table, row, secret),
        flat_baseline=flat_baseline,
    )


def read_contract(path):
    return json.loads(Path(path).read_bytes())


def load_modules():
    modules = {}
    for path in sorted(CONTRACTS.glob("*.json")):
        contract = read_contract(path)
        modules[contract["module"]] = (contract_batch(contract), contract["volume"])
    return modules


MODULES = load_modules()
