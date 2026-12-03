"""Render Delta and Lakeflow Silver assets from their SGH contracts."""

from functools import reduce
from pathlib import Path
import json
import re

SILVER = Path(__file__).resolve().parents[1]
HMAC = "^[0-9a-f]{64}$"
UUID = "^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
TIME = "^(([01][0-9]|2[0-3]):[0-5][0-9](:[0-5][0-9]([.][0-9]{1,6})?)?|24:00(:00([.]0{1,6})?)?)$"


def load(file_name):
    """Split a template file into pieces: each one runs from its @plantilla line to the next."""
    text = Path(__file__).with_name(file_name).read_text(encoding="utf-8")
    parts = re.split(r"^(?:--|#) @plantilla (\w+)\n", text, flags=re.M)
    return {key: body.removesuffix("\n") for key, body in zip(parts[1::2], parts[2::2])}


PIECES = {**load("plantillas.sql"), **load("plantillas.yml")}


def piece(name, **values):
    """Return a piece with every {{marker}} replaced by its value in one pass."""
    return re.sub(r"\{\{(\w+)\}\}", lambda marker: values[marker.group(1)], PIECES[name])


GENERATED = piece("cabecera", origen="contract.json")


def load_rules(folder, tables):
    """Attach to each table its reject and warn rules from <module>/reglas.sql, in file order."""
    path = folder / "reglas.sql"
    text = path.read_text(encoding="utf-8") if path.exists() else ""
    parts = re.split(r"^-- @regla (\w+) (reject|warn) (\S+)\n", text, flags=re.M)
    by_name = {table["name"]: table for table in tables}
    for name, kind, label, condition in zip(parts[1::4], parts[2::4], parts[3::4], parts[4::4]):
        if name not in by_name:
            raise SystemExit(f"{path}: la tabla {name} no está en contract.json")
        by_name[name].setdefault(kind, []).append((label, condition.strip("\n")))


def quote(field):
    return piece("identificador", campo=field)


def reasons(cases):
    if not cases:
        return piece("vacio")
    clauses = ",\n    ".join(
        piece("motivo", condicion=condition, etiqueta=label) for label, condition in cases
    )
    return piece("motivos", clausulas=clauses)


def render_lotes(prefix, receipt_name, table_names, legacy_tables=()):
    names = ", ".join(piece("literal", valor=name) for name in sorted(table_names))
    inventory_check = piece("inventario", nombres=names)
    if legacy_tables:
        legacy = ", ".join(piece("literal", valor=name) for name in sorted(legacy_tables))
        inventory_check = piece("inventario_legado", nombres=names, legado=legacy)
    return piece("lotes", prefijo=prefix, recibo=receipt_name, inventario=inventory_check)


def quality_views(prefix, table):
    base = f"{prefix}_{table}"
    return f"{base}_calidad", f"{base}_fotos"


def typed_expression(field, sql_type, kind):
    if kind in {"hmac", "uuid", "time"}:
        return piece("texto_opcional", campo=field)
    if kind == "text":
        return piece("texto", campo=field)
    return piece("conversion", campo=field, tipo=sql_type)


def technical_rule(field, kind, sql_type):
    if kind in {"hmac", "uuid", "time"}:
        pattern = {"hmac": HMAC, "uuid": UUID, "time": TIME}[kind]
        rule = "patron_minusculas" if kind == "uuid" else "patron"
        return piece(rule, campo=field, patron=pattern)
    if kind in {"cast", "decimal"}:
        missing = piece("conversion_fallida", campo=field)
        if kind == "decimal":
            scale = sql_type.rstrip(")").split(",")[-1]
            return piece("decimales_de_mas", faltante=missing, campo=field, escala=scale)
        return missing
    return None


def render_quality(module, prefix, table):
    table_name = table["name"]
    quality, photos = quality_views(prefix, table_name)
    delta = table["source_mode"] == "delta"
    cols = table["columns"]
    fields = ",\n    ".join(
        piece("columna_tipada", expresion=typed_expression(field, data_type, kind), campo=field)
        for field, data_type, kind, _ in cols
    )
    original = ", ".join(piece("columna_bronce", campo=field) for field, _, kind, _ in cols if kind in {"cast", "decimal"})
    technical = []
    always = [
        ("datos_rescatados", piece("datos_rescatados")),
        ("clave_duplicada_en_lote", piece("clave_duplicada_en_lote")),
    ]
    for field, sql_type, kind, required in cols:
        if field in table["keys"]:
            condition = piece("nulo_o_vacio" if sql_type == "STRING" else "nulo", campo=field)
            always.append((f"clave_requerida:{field}", condition))
        elif required:
            technical.append((f"campo_requerido:{field}", piece("nulo", campo=field)))
        condition = technical_rule(field, kind, sql_type)
        if condition:
            (always if field in table["keys"] else technical).append((f"tipo_invalido:{field}", condition))
    if delta:
        always.append(("operacion_invalida", piece("operacion_invalida")))
    for label, valid in table.get("reject", []):
        technical.append((label, piece("regla_incumplida", regla=valid)))
    alerts = [(label, piece("regla_incumplida", regla=valid)) for label, valid in table.get("warn", [])]
    typed_reasons = reasons(technical)
    alerts_sql = reasons(alerts)
    if delta:
        typed_reasons = piece("solo_upsert", motivos=typed_reasons)
        alerts_sql = piece("solo_upsert", motivos=alerts_sql)
    return piece(
        "calidad", calidad=quality, fotos=photos, prefijo=prefix, modulo=module, tabla=table_name,
        campos=fields,
        linea_original=piece("linea_original", columnas=original) if original else "",
        operacion=piece("columna_operacion") if delta else "",
        claves=", ".join(quote(field) for field in table["keys"]),
        excluir_original=piece("excluir_original") if original else "",
        motivos_fijos=reasons(always), motivos_tipados=typed_reasons, advertencias=alerts_sql,
    )


def exposed(table, column="columna_dato"):
    columns = [piece(column, campo=field) for field, _, _, _ in table["columns"]]
    return ", ".join(columns)


def render_snapshot(module, prefix, table):
    target = table["name"]
    quality, photos = quality_views(prefix, target)
    values = {"modulo": module, "tabla": target, "calidad": quality, "fotos": photos, "columnas": exposed(table)}
    if table["scd"] != "2":
        suffix = "SCD 1" if table["scd"] == "1" else "foto operativa"
        return piece("foto_vigente", detalle=suffix, **values)
    key = ", ".join(quote(field) for field in table["keys"])
    tracked = ", ".join(quote(field) for field in table["history"])
    return piece("historial_scd2", claves=key, seguidas=tracked, **values)


def render_delta(module, prefix, table):
    name = table["name"]
    quality, photos = quality_views(prefix, name)
    eligible = f"{prefix}_{name}_cambios"
    if table["scd"] == "-":
        keys = ", ".join(piece("columna_dato", campo=field) for field in table["keys"])
        return piece("eventos", modulo=module, tabla=name, calidad=quality, fotos=photos, claves=keys,
                     columnas=exposed(table, "columna_evento"))
    key = ", ".join(quote(field) for field in table["keys"])
    tracked = ", ".join(quote(field) for field in table["history"])
    history = piece("seguimiento", columnas=tracked) if tracked else ""
    return piece("cambios_cdc", cambios=eligible, tabla=name, calidad=quality, fotos=photos,
                 columnas=exposed(table), claves=key, scd=table["scd"], seguimiento=history)


def render_quarantine(module, prefix, tables):
    queries = []
    for table in tables:
        name = table["name"]
        quality, photos = quality_views(prefix, name)
        fields = ", ".join(piece("columna_dato", campo=field) for field in table["keys"])
        checks = [piece("hmac_valido", campo=field, patron=HMAC) for field, _, kind, _ in table["columns"]
                  if field in table["keys"] and kind == "hmac"]
        key = piece("clave_json", columnas=fields)
        if checks:
            condition = reduce(lambda left, right: piece("ambas", izquierda=left, derecha=right), checks)
            key = piece("clave_si", condicion=condition, clave=key)
        queries.extend([
            piece("rechazos_fila", tabla=name, clave=key, calidad=quality, fotos=photos),
            piece("rechazos_lote", tabla=name, fotos=photos),
        ])
    statements = piece("union").join(queries)
    active_tables = ", ".join(piece("literal", valor=table["name"]) for table in tables)
    return piece("cuarentena", modulo=module, tablas=active_tables, rechazos=statements)


# Auxiliary batch outputs run after all source tables are available.
DERIVED_SQL = {
    "atenciones": ["historial.sql"],
    "centro_quirurgico": ["alertas_suspension.sql"],
    "economia": ["conciliacion.sql"],
    "farmacia": ["historial_ventas.sql", "stock_por_corte.sql"],
}
CROSS_MODULE_INPUTS = {
    "atenciones": [
        "silver.configuracion.clinical_specialties",
        "silver.configuracion.clinical_offices",
        "silver.configuracion.cie10_catalog",
    ],
}
COMMAND_SEPARATOR = piece("separador_comando")


def write(path, content):
    path.write_text(content, encoding="utf-8", newline="\n")


def render_job(module, prefix, has_native):
    native_tasks = ""
    publish_dependencies = ""
    verified_lot = piece("lote_sin_verificar")
    if has_native:
        native_tasks = piece("tareas_nativas", modulo=module, prefijo=prefix)
        publish_dependencies = piece("dependencias_publicar")
        verified_lot = piece("lote_verificado")
    return piece("job", modulo=module, tareas_nativas=native_tasks,
                 dependencias_publicar=publish_dependencies, lote_verificado=verified_lot)


def write_bundle(folder, module, prefix, control, lot_view, quality, native, batch, dependencies=None):
    resources = folder / "resources"
    resources.mkdir(exist_ok=True)
    write(folder / "databricks.yml", piece("databricks", prefijo=prefix))
    write(resources / "job.yml", render_job(module, prefix, bool(native)))

    pipeline_config = resources / "pipeline.yml"
    if native:
        native_libraries = ["lotes.sql", *native["quality"], *native["outputs"]]
        libraries = "\n".join(piece("libreria", archivo=name) for name in native_libraries)
        config_scope = "admision" if module == "admision" else "silver"
        write(pipeline_config, piece("pipeline", prefijo=prefix, modulo=module, ambito=config_scope,
                                     control=control, librerias=libraries))
    else:
        pipeline_config.unlink(missing_ok=True)

    manifest = {
        "module": module,
        "control_path": control,
        "lotes_view": lot_view,
        "quality_sql": quality,
        "batch_sql": batch,
        "requires_tables": dependencies or [],
    }
    write(folder / "publicacion.json", json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")


def render_bundle(folder, specification):
    module = specification["module"]
    # Preserve existing bundle resource keys and pipeline-local dataset names.
    prefix = specification.get("pipeline_prefix", module)
    control = f"/Volumes/bronze/{module}/{specification['volume']}/{specification['controls']}"
    tables = specification["tables"]
    load_rules(folder, tables)
    sql = folder / "sql"
    sql.mkdir(exist_ok=True)
    write(sql / "lotes.sql", GENERATED + render_lotes(
        prefix, specification["receipt_bundle"], [t["name"] for t in tables],
        specification.get("legacy_receipt_tables", ()),
    ))
    write(sql / "calidad.sql", GENERATED + COMMAND_SEPARATOR.join(
        render_quality(module, prefix, table) for table in tables
    ))
    write(sql / "cuarentena.sql", GENERATED + render_quarantine(module, prefix, tables))

    native_files = []
    batch_files = []
    for table in tables:
        if not table.get("publish", True):
            continue
        name = table["name"]
        strategy = render_delta if table["source_mode"] == "delta" else render_snapshot
        target = strategy(module, prefix, table)
        file = f"{name}.sql"
        write(sql / file, GENERATED + target)
        has_native = table["scd"] == "2" or (table["source_mode"] == "delta" and table["scd"] != "-")
        (native_files if has_native else batch_files).append(file)

    native = {"quality": ["calidad.sql"], "outputs": sorted(native_files)} if native_files else None
    batch = sorted(batch_files) + DERIVED_SQL.get(module, []) + ["cuarentena.sql"]
    write_bundle(folder, module, prefix, control, f"{prefix}_lotes_silver", ["calidad.sql"], native,
                 batch, CROSS_MODULE_INPUTS.get(module))
    # The piece with an empty table name is the header that opens each Delta table.
    delta_header = piece("tabla_delta", tabla="")
    batch_outputs = sum((sql / file).read_text(encoding="utf-8").count(delta_header) for file in batch)
    return len(native_files), batch_outputs


def render_admision(folder):
    sql = folder / "sql"
    # The batch reads the same marker files as the private stream.
    # The frozen receipt view filters out concurrently confirmed lots from quarantine.
    source = (sql / "affiliations.sql").read_text(encoding="utf-8")
    query = source.split(piece("inicio_consulta"), 1)[1].split(piece("fin_sentencia"), 1)[0]
    batch_quality = "afiliaciones_cuarentena.sql"
    write(sql / batch_quality, piece("cabecera", origen="affiliations.sql") + piece(
        "afiliaciones_calidad", consulta=query.replace(piece("lectura_continua"), piece("lectura_lote"), 1)))
    native = {"quality": ["catalogos.sql"], "outputs": ["affiliations.sql"]}
    batch = ["sex.sql", "cuarentena.sql"]
    write_bundle(folder, "admision", "admision", "/Volumes/bronze/admision/ingesta/docker",
                 "admision_lotes_confirmados", ["catalogos.sql", batch_quality], native, batch)
    return 1, len(batch) - 1


def main():
    native, batch = render_admision(SILVER / "admision")
    print(f"admision {native} CDC + {batch} Delta")
    for path in sorted(SILVER.glob("*/contract.json")):
        native, batch = render_bundle(path.parent, json.loads(path.read_bytes()))
        print(f"{path.parent.name} {native} CDC + {batch} Delta")


if __name__ == "__main__":
    main()
