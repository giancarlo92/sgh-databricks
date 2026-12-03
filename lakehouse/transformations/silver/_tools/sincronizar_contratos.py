"""Alinea los contract.json de Silver con el esquema completo del origen.

Lee datagen/conector/schema/sgh_origen.json, el mismo esquema que usa el conector, y para
cada tabla del contrato:
- conserva el tipo, la regla y la obligatoriedad de las columnas que ya estaban tipadas;
- agrega las columnas del origen que faltaban, con el tipo de Silver que corresponde a su tipo
  de PostgreSQL y como opcionales;
- quita las columnas que ya no existen en el origen;
- cambia los antiguos seudónimos ("hmac") por el tipo real: UUID o entero.

Después de ejecutarlo, ejecuta `python -B lakehouse/transformations/silver/_tools/generate.py` para regenerar el SQL.
"""

import json
from pathlib import Path

SILVER = Path(__file__).resolve().parents[1]
ORIGEN = json.loads((SILVER.parents[2] / "datagen" / "conector" / "schema" / "sgh_origen.json")
                    .read_text(encoding="utf-8"))


def tipo_silver(tipo, precision, escala):
    """Tipo y regla de Silver para un tipo de PostgreSQL."""
    if tipo == "integer":
        return "INT", "cast"
    if tipo == "smallint":
        return "SMALLINT", "cast"
    if tipo == "bigint":
        return "BIGINT", "cast"
    if tipo in ("numeric", "decimal"):
        if precision is None:
            return "DECIMAL(22,6)", "decimal"
        return f"DECIMAL({precision},{escala or 0})", "decimal"
    if tipo == "boolean":
        return "BOOLEAN", "cast"
    if tipo.startswith("timestamp"):
        return "TIMESTAMP", "cast"
    if tipo == "date":
        return "DATE", "cast"
    if tipo.startswith("time"):
        return "STRING", "time"
    if tipo == "uuid":
        return "STRING", "uuid"
    return "STRING", "text"


def sincronizar(tabla):
    origen = ORIGEN[tabla["name"]]
    actuales = {columna[0]: columna for columna in tabla["columns"]}
    columnas = []
    for nombre, tipo, precision, escala, _nulo in origen:
        nuevo_tipo, regla = tipo_silver(tipo, precision, escala)
        if nombre in actuales and actuales[nombre][2] != "hmac":
            columnas.append(actuales[nombre])
            continue
        requerida = actuales[nombre][3] if nombre in actuales else False
        columnas.append([nombre, nuevo_tipo, regla, requerida])
    quitadas = sorted(set(actuales) - {c[0] for c in columnas})
    agregadas = sorted({c[0] for c in columnas} - set(actuales))
    tabla["columns"] = columnas
    return agregadas, quitadas


def main():
    for ruta in sorted(SILVER.glob("*/contract.json")):
        contrato = json.loads(ruta.read_text(encoding="utf-8"))
        contrato["legacy_receipt_tables"] = []
        resumen = []
        for tabla in contrato["tables"]:
            agregadas, quitadas = sincronizar(tabla)
            if agregadas or quitadas:
                resumen.append(f"{tabla['name']} +{len(agregadas)} -{len(quitadas)}"
                               + (f" (quitadas: {', '.join(quitadas)})" if quitadas else ""))
        ruta.write_text(json.dumps(contrato, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
        print(ruta.parent.name + ": " + ("; ".join(resumen) or "sin cambios"))


if __name__ == "__main__":
    main()
