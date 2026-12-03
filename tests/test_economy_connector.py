from importlib import util
from pathlib import Path
import unittest

import economy

COLUMNS = {table["table"]: table["columns"] for table in economy.CONTRACT["tables"]}
_GENERADOR = util.spec_from_file_location(
    "generar_extraccion", Path(economy.__file__).parent / "_tools" / "generar_extraccion.py")
generador = util.module_from_spec(_GENERADOR)
_GENERADOR.loader.exec_module(generador)


def source_row(table, **values):
    row = dict.fromkeys(COLUMNS[table])
    row.update(values)
    return row


class EconomyProjection(unittest.TestCase):
    def test_actors_and_patients_keep_their_real_identifiers(self):
        cashier = "11111111-2222-3333-4444-555555555555"
        voucher = economy.BATCH.project_row(
            "payment_voucher",
            source_row(
                "payment_voucher", id=3, affiliation_id=27, created_by=cashier, total="99999999.999991",
                patient_or_buyer_full_name="Ana Luna", external_buyer_document="40123456",
            ),
            None,
        )
        self.assertEqual(voucher["created_by"], cashier)
        self.assertEqual(voucher["affiliation_id"], 27)
        self.assertEqual(voucher["total"], "99999999.999991")
        self.assertEqual(voucher["patient_or_buyer_full_name"], "Ana Luna")
        self.assertEqual(voucher["external_buyer_document"], "40123456")

    def test_cash_movements_use_the_current_cash_in_out_tables(self):
        self.assertIn("cash_in_out", COLUMNS)
        self.assertIn("in_out_type_id", COLUMNS["cash_in_out"])
        self.assertNotIn("cash_outflows", COLUMNS)
        sql = (Path(economy.__file__).parent / "postgres/economy.sql").read_text(encoding="utf-8")
        modulo = generador.ALCANCE["economia"]
        self.assertEqual(sql, generador.sql_modulo(modulo))
        self.assertIn("cash_in_out", [entrada["tabla"] for entrada in modulo["tablas"]])
        self.assertNotIn("cash_outflows", sql)
        self.assertIn(generador.pieza("columna_origen_texto", columna="total"), sql)

    def test_decimals_must_arrive_as_text(self):
        with self.assertRaisesRegex(ValueError, "must arrive as text"):
            economy.BATCH.project_row("payment_voucher", source_row("payment_voucher", id=3, total=19.9), None)


if __name__ == "__main__":
    unittest.main()
