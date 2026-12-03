import unittest
import json
from pathlib import Path

from batches import Batch
from projected import MODULES

CONNECTOR = Path(__file__).resolve().parents[1] / "datagen/conector"


def contract_columns(module):
    path = CONNECTOR / "contracts" / f"{module}.json"
    return {table["table"]: table["columns"] for table in json.loads(path.read_bytes())["tables"]}


class ModuleProjection(unittest.TestCase):
    def test_pharmacy_sale_keeps_seller_and_external_buyer(self):
        batch, _ = MODULES["farmacia"]
        columns = contract_columns("farmacia")
        seller = "11111111-2222-3333-4444-555555555555"
        sale = dict.fromkeys(columns["pharmacy_dispensation_sale"])
        sale.update(created_by=seller, external_full_name="Ana Luna", external_document="40123456")
        projected = batch.project_row("pharmacy_dispensation_sale", sale, None)
        self.assertEqual(projected["created_by"], seller)
        self.assertEqual(projected["external_full_name"], "Ana Luna")
        self.assertEqual(projected["external_document"], "40123456")

    def test_staff_travel_with_name_and_real_identifier(self):
        batch, _ = MODULES["personal"]
        columns = contract_columns("personal")
        staff_id = "11111111-2222-3333-4444-555555555555"
        row = dict.fromkeys(columns["user_details"])
        row.update(id=staff_id, name="Luis", last_name="Valle", cmp="12345", document="12345678")
        staff = batch.project_row("user_details", row, None)
        self.assertEqual(staff["id"], staff_id)
        self.assertEqual((staff["name"], staff["last_name"], staff["cmp"]), ("Luis", "Valle", "12345"))
        self.assertEqual(staff["document"], "12345678")

    def test_every_contract_column_is_extracted_by_its_sql(self):
        for path in sorted((CONNECTOR / "contracts").rglob("*.json")):
            contract = json.loads(path.read_bytes())
            sql_name = {"admision": "admission", "agendamiento_medico": "scheduling", "economia": "economy"}.get(
                contract["module"], contract["module"])
            sql = (CONNECTOR / "postgres" / f"{sql_name}.sql").read_text(encoding="utf-8")
            for table in contract["tables"]:
                with self.subTest(table=table["table"]):
                    self.assertIn(f"'table', '{table['table']}'", sql)
                    for column in table["columns"]:
                        self.assertIn(f'"{column}"', sql)

    def test_decimal_text_is_preserved_instead_of_accepting_a_json_float(self):
        batch, _ = MODULES["configuracion"]
        service = dict.fromkeys(contract_columns("configuracion")["service_catalog_product_plan"])
        service.update(id=1, price="19.90123456")
        self.assertEqual(batch.project_row("service_catalog_product_plan", service, None)["price"], "19.90123456")
        with self.assertRaisesRegex(ValueError, "must arrive as text"):
            batch.project_row("service_catalog_product_plan", dict(service, price=19.9), None)

    def test_composite_keys_preserve_distinct_rows_and_both_delete_fields(self):
        table = "team_role_profession"
        batch = Batch("cirugia", {table: ("role_id", "profession_id")}, {table}, lambda _, row, key: row)
        metadata = {"snapshot_at": "2026-11-24T09:00:00.000000Z"}
        nurse = {"table": table, "row": {"role_id": 4, "profession_id": 1}}
        surgeon = {"table": table, "row": {"role_id": 4, "profession_id": 2}}
        original = batch.build_snapshot([metadata, nurse, surgeon], {}, {}, None)
        repeated = batch.build_snapshot([metadata, surgeon], {}, original["fingerprints"], None)
        self.assertEqual(repeated["tables"][table], [{"role_id": 4, "profession_id": 1, "change_type": "DELETE"}])
        with self.assertRaisesRegex(ValueError, "Duplicated key"):
            batch.build_snapshot([metadata, surgeon, surgeon], {}, {}, None)


if __name__ == "__main__":
    unittest.main()
