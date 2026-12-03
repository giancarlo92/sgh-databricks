# Databricks notebook source
# MAGIC %md
# MAGIC # SGH · Publicación de Silver
# MAGIC
# MAGIC Ejecuta, en una misma sesión, los archivos SQL del módulo que indica su `publicacion.json`: verifica el
# MAGIC lote de Bronze, aplica las vistas de calidad y publica las tablas por lote. El SQL está en los archivos;
# MAGIC aquí solo se ordena su ejecución y se comprueba que Bronze no avance entre la verificación y la publicación.

# COMMAND ----------

import json
from pathlib import Path


def statements(path, manifest):
    sql_text = path.read_text(encoding="utf-8")
    for scope in ("silver", "admision"):
        token = f"${{sgh.{scope}.control_path}}"
        sql_text = sql_text.replace(token, manifest["control_path"])
    return [statement.strip() for statement in sql_text.split("-- COMMAND ----------") if statement.strip()]


def execute_file(path, manifest):
    for statement in statements(path, manifest):
        spark.sql(statement).collect()


def check_dependencies(manifest):
    missing = [table for table in manifest["requires_tables"] if not spark.catalog.tableExists(table)]
    if missing:
        raise RuntimeError("Publica primero las dependencias de Silver: " + ", ".join(missing))


def confirmed_lots(sql_path, manifest):
    execute_file(sql_path / "lotes.sql", manifest)
    lotes = spark.table(manifest["lotes_view"])
    rows = lotes.collect()
    if not rows:
        raise RuntimeError(f"Bronce de {manifest['module']} aún no tiene un lote confirmado y válido.")
    latest = max(rows, key=lambda row: (row.snapshot_at, row.ingest_run_id))
    return lotes.schema, rows, latest.ingest_run_id


def main():
    dbutils.widgets.text("manifiesto_path", "")
    dbutils.widgets.text("fase", "")
    dbutils.widgets.text("lote_verificado", "")
    path = Path(dbutils.widgets.get("manifiesto_path"))
    phase = dbutils.widgets.get("fase")
    expected_lot = dbutils.widgets.get("lote_verificado")
    if not path.is_absolute() or phase not in {"verificar", "publicar"}:
        raise ValueError("El job debe pasar el manifiesto y una fase de Silver válida.")

    manifest = json.loads(path.read_text(encoding="utf-8"))
    sql_path = path.parent / "sql"
    spark.conf.set("spark.sql.session.timeZone", "UTC")
    spark.catalog.setCurrentCatalog("silver")
    spark.catalog.setCurrentDatabase(manifest["module"])
    check_dependencies(manifest)
    schema, rows, run_id = confirmed_lots(sql_path, manifest)

    if phase == "verificar":
        dbutils.jobs.taskValues.set(key="ingest_run_id", value=run_id)
        print(f"Lote {run_id} de Bronce verificado para {manifest['module']}.")
        return

    if expected_lot and expected_lot != run_id:
        raise RuntimeError(
            f"Bronce avanzó del lote {expected_lot} al {run_id} durante la actualización CDC. "
            "Vuelve a ejecutar el job de Silver desde la verificación."
        )

    execute_file(path.parents[1] / "_shared" / "sql" / "cuarentena_tabla.sql", manifest)

    # Keep the same confirmed receipts for every table, even if a new Bronze lot arrives mid-run.
    spark.createDataFrame(rows, schema=schema).createOrReplaceTempView(manifest["lotes_view"])
    for file in manifest["quality_sql"]:
        execute_file(sql_path / file, manifest)
    for file in manifest["batch_sql"]:
        execute_file(sql_path / file, manifest)
    print(f"Silver {manifest['module']} publicado hasta el lote {run_id}.")


main()
