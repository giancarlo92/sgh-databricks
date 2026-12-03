# Databricks notebook source

# MAGIC %md
# MAGIC # SGH · Lote de Bronze
# MAGIC
# MAGIC Pide un lote al conector (o lo inventa, si la fuente es sintética), lo carga en las tablas Delta del módulo y lo confirma.
# MAGIC Python es necesario aquí: escribe órdenes en el volumen, espera la respuesta del conector y encadena recibos.
# MAGIC Las lecturas de cada tabla (`<módulo>/sql`) y las consultas al catálogo (`_shared/sql`) están en archivos `.sql`.

# COMMAND ----------

import functools
import json
from pathlib import Path
import re
import sys
import time

from pyspark.sql import functions as F
from pyspark.sql.types import StructField, StructType


for widget in ("ingress_volume", "run_id", "action", "module", "table_keys", "sql_directory"):
    dbutils.widgets.text(widget, "")
dbutils.widgets.text("modo", "lote")
dbutils.widgets.text("legacy_receipt_tables", "[]")
# fuente: base = el conector de la base; sintetica = datos inventados aquí mismo (datagen/conector/fuente_sintetica.py).
dbutils.widgets.text("fuente", "base")
dbutils.widgets.text("directorio_conector", "")
dbutils.widgets.text("meses", "3")
dbutils.widgets.text("corte", "")

module = dbutils.widgets.get("module")
TABLE_KEYS = json.loads(dbutils.widgets.get("table_keys"))
if module not in {
    "admision", "agendamiento_medico", "atenciones", "centro_quirurgico",
    "configuracion", "economia", "eventos", "farmacia", "personal",
}:
    raise ValueError("El Job debe indicar un módulo de Bronce válido.")
bundle_name = "cirugia" if module == "centro_quirurgico" else module
identifier = re.compile(r"[a-z_][a-z_0-9]*")
if not isinstance(TABLE_KEYS, dict) or not TABLE_KEYS or not all(
    identifier.fullmatch(table) and isinstance(keys, list) and keys
    and all(isinstance(key, str) and identifier.fullmatch(key) for key in keys)
    for table, keys in TABLE_KEYS.items()
):
    raise ValueError("El Job debe indicar las tablas y sus claves de origen.")

legacy_tables = json.loads(dbutils.widgets.get("legacy_receipt_tables"))
active_tables = set(TABLE_KEYS)
if not isinstance(legacy_tables, list) or not all(
    isinstance(table, str) and identifier.fullmatch(table) for table in legacy_tables
):
    raise ValueError("Inventario histórico de Bronze inválido.")
accepted_table_sets = (active_tables,)
if legacy_tables:
    legacy_table_set = set(legacy_tables)
    if len(legacy_table_set) != len(legacy_tables) or not active_tables < legacy_table_set:
        raise ValueError("El inventario histórico debe contener el inventario publicado.")
    accepted_table_sets += (legacy_table_set,)

volume = dbutils.widgets.get("ingress_volume").rstrip("/")
run_id = dbutils.widgets.get("run_id")
action = dbutils.widgets.get("action")
mode = dbutils.widgets.get("modo")
if mode not in {"lote", "historico"} or (mode == "historico" and action != "cargar"):
    raise ValueError("Modo de carga de Bronze desconocido.")
volume_match = re.fullmatch(r"/Volumes/([A-Za-z0-9_-]+)/([A-Za-z0-9_-]+)/[A-Za-z0-9_-]+", volume)
run_number = re.compile(r"[0-9]+")
if not volume_match or (mode == "lote" and not run_number.fullmatch(run_id)):
    raise ValueError("El Job debe enviar un volumen de Unity Catalog y un identificador de ejecución.")
if mode == "historico" and run_id and not run_number.fullmatch(run_id):
    raise ValueError("El identificador del lote histórico debe ser numérico.")
catalog, schema = volume_match.groups()
control = f"{volume}/docker"
if module == "agendamiento_medico":
    control += "/agendamiento_medico"
requests = f"{control}/requests"
results = f"{control}/results"
commits = f"{control}/commits"


def file_exists(directory, batch_id):
    return any(item.name == f"{batch_id}.json" for item in dbutils.fs.ls(directory))


def read_json(path):
    return json.loads(dbutils.fs.head(path, 16384))


def commit_markers():
    markers = []
    for item in dbutils.fs.ls(commits):
        match = re.fullmatch(r"([0-9]+)\.json", item.name)
        if match:
            marker = read_json(item.path)
            if marker.get("run_id") != match.group(1) or not marker.get("snapshot_at"):
                raise RuntimeError("Marcador de confirmación inválido en Bronze.")
            markers.append(marker)
    return sorted(markers, key=lambda marker: (marker["snapshot_at"], marker["run_id"]))


def get_receipt(batch_id):
    receipt = read_json(f"{results}/{batch_id}.json")
    if receipt.get("bundle") != bundle_name or receipt.get("run_id") != batch_id:
        raise RuntimeError("La confirmación no corresponde a este lote del módulo.")
    if receipt.get("status") != "succeeded":
        raise RuntimeError(receipt.get("error", "El conector no completó la extracción."))
    tables = receipt.get("tables")
    if not isinstance(tables, dict) or set(tables) not in accepted_table_sets:
        raise RuntimeError("La confirmación no coincide con un inventario conocido del módulo.")
    for table, result in tables.items():
        if result["path"] != f"{table}/{batch_id}.jsonl" or type(result["rows"]) is not int or result["rows"] < 0:
            raise RuntimeError(f"Archivo o conteo inesperado para {table}.")
    return receipt


def marker_for(receipt):
    return {"run_id": receipt["run_id"], "snapshot_at": receipt["snapshot_at"]}


def check_base(receipt):
    batch_id = receipt["run_id"]
    if file_exists(commits, batch_id):
        if read_json(f"{commits}/{batch_id}.json") != marker_for(receipt):
            raise RuntimeError("Ya existe otra confirmación para el lote del módulo.")
        return True

    markers = commit_markers()
    base = markers[-1]["run_id"] if markers else None
    if receipt.get("base_run_id") != base:
        raise RuntimeError("La foto base del módulo avanzó durante la ejecución.")
    return False


def submit():
    directories = (requests, results, commits, f"{control}/fingerprints")
    for directory in (*directories, *(f"{volume}/{table}" for table in TABLE_KEYS)):
        dbutils.fs.mkdirs(directory)

    markers = commit_markers()
    base = markers[-1]["run_id"] if markers else None
    order = {"bundle": bundle_name, "run_id": run_id, "base_run_id": base}
    order_path = f"{requests}/{run_id}.json"
    if file_exists(requests, run_id):
        saved = read_json(order_path)
        if saved != order and base != run_id:
            raise RuntimeError("La orden existente del módulo pertenece a otra foto base.")
    else:
        dbutils.fs.put(order_path, json.dumps(order, sort_keys=True), overwrite=False)

    if dbutils.widgets.get("fuente") == "sintetica" and not file_exists(results, run_id):
        sys.path.insert(0, dbutils.widgets.get("directorio_conector"))
        import fuente_sintetica
        fuente_sintetica.atender(
            spark, volume, control.removeprefix(f"{volume}/"), module, run_id,
            dbutils.widgets.get("meses"), dbutils.widgets.get("corte"),
        )

    deadline = time.monotonic() + 400
    while time.monotonic() < deadline:
        if file_exists(results, run_id):
            receipt = get_receipt(run_id)
            counts = {table: receipt["tables"][table]["rows"] for table in TABLE_KEYS}
            print(json.dumps(counts, sort_keys=True))
            return
        time.sleep(4)
    raise TimeoutError(f"El conector no confirmó el lote del módulo {run_id} a tiempo.")


def target_name(table):
    # Los nombres ya se validaron con el patrón de identificadores.
    return f"{catalog}.{schema}.{table}"


def consulta_compartida(archivo, **parametros):
    """Ejecuta un archivo de _shared/sql con sus parámetros. sql_directory es <archivos del bundle>/<módulo>/sql."""
    ruta = Path(dbutils.widgets.get("sql_directory")).parents[1] / "_shared" / "sql" / archivo
    return spark.sql(ruta.read_text(encoding="utf-8"), args=parametros)


def verify(receipt):
    batch_id = receipt["run_id"]
    counts = [
        spark.table(target_name(table))
        .filter(F.col("ingest_run_id") == batch_id)
        .agg(
            F.lit(table).alias("table_name"),
            F.count("*").alias("rows_loaded"),
            F.countDistinct(*[F.col(key) for key in keys]).alias("unique_keys"),
            F.count_if(F.col("_rescued_data").isNotNull()).alias("rescued"),
        )
        for table, keys in TABLE_KEYS.items()
    ]
    loaded = functools.reduce(lambda a, b: a.unionByName(b), counts).collect()
    for row in loaded:
        expected = receipt["tables"][row.table_name]["rows"]
        if row.rows_loaded != expected or row.unique_keys != expected or row.rescued:
            raise RuntimeError(f"El lote {batch_id} no coincide con Bronze en {row.table_name}.")


def confirm():
    receipt = get_receipt(run_id)
    already_confirmed = check_base(receipt)
    verify(receipt)

    if not already_confirmed:
        dbutils.fs.put(
            f"{commits}/{run_id}.json", json.dumps(marker_for(receipt), sort_keys=True), overwrite=False,
        )
    print(f"Lote {run_id} confirmado para {len(TABLE_KEYS)} tablas.")


def historical_receipts():
    accepted = []
    base = None
    for marker in commit_markers():
        batch_id = marker["run_id"]
        receipt = get_receipt(batch_id)
        if marker != marker_for(receipt) or receipt.get("base_run_id") != base:
            raise RuntimeError(f"El lote {batch_id} rompe la cadena de confirmaciones de Bronze.")
        base = batch_id
        if not run_id or run_id == batch_id:
            accepted.append(receipt)
    if not accepted:
        raise RuntimeError("No hay lotes históricos confirmados para restaurar.")
    return accepted


def existing_delta_tables():
    existing = set()
    for table in consulta_compartida("tablas_existentes.sql", catalogo=catalog, esquema=schema).collect():
        if table.table_name not in TABLE_KEYS:
            continue
        if table.table_type != "MANAGED" or (table.data_source_format or "").upper() != "DELTA":
            raise RuntimeError(f"{target_name(table.table_name)} debe ser una tabla Delta administrada.")
        existing.add(table.table_name)
    return existing


def check_source(frame, table, batch_id, expected):
    keys = [F.col(key) for key in TABLE_KEYS[table]]
    stats = frame.agg(
        F.count("*").alias("rows_loaded"),
        F.countDistinct(*keys).alias("unique_keys"),
        F.count_if(F.col("_rescued_data").isNotNull()).alias("rescued"),
        F.count_if(~F.col("ingest_run_id").eqNullSafe(batch_id)).alias("other_batch"),
    ).first()
    if stats.rows_loaded != expected or stats.unique_keys != expected or stats.rescued or stats.other_batch:
        raise RuntimeError(f"El archivo de {table} no coincide con el recibo del lote {batch_id}.")


def load():
    directory = dbutils.widgets.get("sql_directory").rstrip("/")
    if not directory.startswith("/Workspace/") or not directory.endswith(f"/{module}/sql"):
        raise ValueError("El Job debe indicar el directorio absoluto de SQL del módulo.")
    readers = {
        table: (Path(directory) / f"{table}.sql").read_text(encoding="utf-8")
        for table in TABLE_KEYS
    }
    if mode == "historico":
        receipts = historical_receipts()
    else:
        receipt = get_receipt(run_id)
        check_base(receipt)
        receipts = [receipt]

    existing = existing_delta_tables()
    for table, reader in readers.items():
        target = target_name(table)
        if table in existing:
            property_row = consulta_compartida("append_only.sql", tabla=target).first()
            if property_row is None or (property_row.value or "").lower() != "true":
                raise RuntimeError(f"{target} debe tener delta.appendOnly=true.")
        for receipt in receipts:
            batch_id = receipt["run_id"]
            result = receipt["tables"][table]
            frame = spark.sql(reader, args={"batch_path": f"{volume}/{result['path']}"})
            check_source(frame, table, batch_id, result["rows"])
            if table not in existing:
                # Tabla nueva: mismas columnas que el lector, todas opcionales, y solo de anexado.
                schema_nullable = StructType([StructField(f.name, f.dataType, True) for f in frame.schema])
                (spark.createDataFrame([], schema_nullable).writeTo(target).using("delta")
                 .tableProperty("delta.appendOnly", "true").create())
                existing.add(table)
            if result["rows"]:
                txn_app_id = f"sgh-bronze:{catalog}:{schema}:{table}:{batch_id}"
                (frame.write.format("delta").mode("append")
                 .option("txnAppId", txn_app_id).option("txnVersion", 0).saveAsTable(target))

    for receipt in receipts:
        verify(receipt)
        print(f"Lote {receipt['run_id']} cargado y verificado en {len(TABLE_KEYS)} tablas Delta.")


if action == "solicitar":
    submit()
elif action == "cargar":
    load()
elif action == "confirmar":
    confirm()
else:
    raise ValueError("Acción de Bronce desconocida.")
