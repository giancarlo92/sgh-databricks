"""Genera la extracción completa de SGH desde el esquema de origen.

Entradas, en datagen/conector/schema:
- alcance.json: módulos, tablas migradas a Bronze, sus claves y su modo (full o delta).
- sgh_origen.json: columnas de esas tablas en PostgreSQL (nombre, tipo, precisión, escala, nulo).

El SQL está en _tools/extraccion.sql, una pieza por bloque; este script solo elige las piezas y las llena.

Salidas:
- postgres/<módulo>.sql: lectura de solo lectura con todas las columnas de cada tabla, sin seudónimos.
  Los numéricos salen como texto para conservar su precisión hasta el tipado de Silver.
- contracts/<módulo>.json para los módulos genéricos y contracts/base/<módulo>.json para
  Admisión, Agendamiento médico y Economía, que tienen su propio proceso incremental.
- lakehouse/transformations/bronze/<módulo>/sql/<tabla>.sql: lector de cada lote con todas las columnas como texto.

Para refrescar el esquema, vuelve a exportar information_schema.columns de las tablas del
alcance a sgh_origen.json. Ejecuta `python -B _tools/generar_extraccion.py` desde
datagen/conector y revisa el diff antes de desplegar.
"""

import json
from pathlib import Path

CONECTOR = Path(__file__).resolve().parents[1]
BRONZE = CONECTOR.parents[1] / "lakehouse" / "transformations" / "bronze"
ALCANCE = json.loads((CONECTOR / "schema" / "alcance.json").read_text(encoding="utf-8"))
ORIGEN = json.loads((CONECTOR / "schema" / "sgh_origen.json").read_text(encoding="utf-8"))
NUMERICOS = {"numeric", "decimal", "money"}
MARCA = "-- @plantilla "


def leer_piezas(ruta):
    """Piezas del archivo de plantillas por nombre, sin el último salto de línea de cada una."""
    piezas, nombre, lineas = {}, None, []
    for linea in ruta.read_text(encoding="utf-8").splitlines():
        if linea.startswith(MARCA):
            if nombre:
                piezas[nombre] = "\n".join(lineas)
            nombre, lineas = linea[len(MARCA):].strip(), []
        elif nombre:
            lineas.append(linea)
    if nombre:
        piezas[nombre] = "\n".join(lineas)
    return piezas


PIEZAS = leer_piezas(Path(__file__).with_name("extraccion.sql"))


def pieza(nombre, **valores):
    texto = PIEZAS[nombre]
    for marcador, valor in valores.items():
        texto = texto.replace("{{" + marcador + "}}", valor)
    return texto


def columnas(tabla):
    if tabla not in ORIGEN:
        raise ValueError(f"La tabla sgh.{tabla} no está en sgh_origen.json")
    return ORIGEN[tabla]


def decimales(tabla):
    return [c[0] for c in columnas(tabla) if c[1] in NUMERICOS]


def sql_modulo(modulo):
    partes = [pieza("encabezado")]
    for entrada in modulo["tablas"]:
        tabla = entrada["tabla"]
        lista = [pieza("columna_origen_texto" if tipo in NUMERICOS else "columna_origen", columna=nombre)
                 for nombre, tipo, *_ in columnas(tabla)]
        orden = ", ".join(pieza("columna_origen", columna=clave) for clave in entrada["claves"])
        partes.append(pieza("tabla", tabla=tabla, columnas=",\n    ".join(lista), orden=orden))
    partes.append(pieza("cierre"))
    return "\n\n".join(partes) + "\n"


def contrato(modulo, carpeta):
    tablas = [{
        "table": e["tabla"],
        "keys": e["claves"],
        "mode": e["modo"],
        "columns": [c[0] for c in columnas(e["tabla"])],
        "decimalColumns": decimales(e["tabla"]),
    } for e in modulo["tablas"]]
    base = modulo.get("contrato", {"module": modulo["conector"], "folder": carpeta})
    return {**base, "tables": tablas}


def lector_bronze(carpeta, entrada, titulo):
    tabla = entrada["tabla"]
    nombres = [c[0] for c in columnas(tabla)]
    if entrada["modo"] == "delta":
        nombres.append("change_type")
    nombres.append("ingest_run_id")
    seleccion = ",\n".join(pieza("columna_lector", columna=n) for n in nombres)
    esquema = ", ".join([pieza("columna_esquema", columna=n) for n in nombres] + [pieza("columna_rescatada")])
    return pieza("lector_bronze", titulo=titulo, tabla=tabla, seleccion=seleccion, esquema=esquema) + "\n"


def escribir(ruta, texto):
    ruta.parent.mkdir(parents=True, exist_ok=True)
    ruta.write_text(texto, encoding="utf-8", newline="\n")


TITULOS = {
    "admision": "Admisión", "agendamiento_medico": "Agendamiento médico", "atenciones": "Atenciones",
    "centro_quirurgico": "Centro Quirúrgico", "configuracion": "Configuraciones", "economia": "Economía",
    "farmacia": "Farmacia", "personal": "Personal",
}


def main():
    total_tablas = total_columnas = 0
    for carpeta, modulo in ALCANCE.items():
        escribir(CONECTOR / "postgres" / modulo["sql"], sql_modulo(modulo))
        if "contrato" in modulo:
            destino = CONECTOR / "contracts" / f"{modulo['conector']}.json"
        else:
            destino = CONECTOR / "contracts" / "base" / f"{modulo['conector']}.json"
        escribir(destino, json.dumps(contrato(modulo, carpeta), ensure_ascii=False, indent=2) + "\n")
        for entrada in modulo["tablas"]:
            escribir(BRONZE / carpeta / "sql" / f"{entrada['tabla']}.sql",
                     lector_bronze(carpeta, entrada, TITULOS[carpeta]))
            total_tablas += 1
            total_columnas += len(columnas(entrada["tabla"]))
    print(f"{total_tablas} tablas y {total_columnas} columnas generadas")


if __name__ == "__main__":
    main()
