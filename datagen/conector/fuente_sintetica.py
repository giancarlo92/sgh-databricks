"""Segunda fuente del conector de SGH: datos inventados dentro de Databricks.

Usa el mismo código del conector que lee la base (Batch: contratos, huellas, altas, cambios y bajas, recibo). Solo
cambian dos piezas: el volumen se lee como carpeta y las filas salen de las vistas de sintetica/*.sql.

Candado: si el volumen ya tiene lotes que no son de esta fuente, se detiene sin escribir nada.
"""

from datetime import date, datetime, timedelta, timezone
from functools import partial
import json
from pathlib import Path
import tempfile

import admission
import economy
from projected import MODULES, read_contract, CONTRACTS
import scheduling
from transport import FilesError, encode_json

AQUI = Path(__file__).parent
MARCA = "sintetica.json"
LOTES = {batch.name: batch for batch in (admission.BATCH, scheduling.BATCH, economy.BATCH)}
LOTES.update({name: batch for name, (batch, _) in MODULES.items()})


class CarpetaVolumen:
    """Las mismas operaciones de transport.Volume sobre /Volumes montado como carpeta."""

    def __init__(self, path):
        self.path = Path(path)

    def request(self, method, kind, relative, content=None, **parameters):
        file = self.path / relative
        if method != "GET" or not file.exists():
            raise FilesError(404 if method == "GET" else 405, relative)
        return file.read_bytes()

    def create_same_file(self, relative, content):
        file = self.path / relative
        if file.exists():
            if file.read_bytes() != content:
                raise ValueError(f"A different file already exists at {relative}")
            return True
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_bytes(content)
        return False


def contrato(nombre):
    ruta = CONTRACTS / f"{nombre}.json"
    return read_contract(ruta if ruta.exists() else CONTRACTS / "base" / f"{nombre}.json")


def preparar(volumen, control, configuracion, meses, hoy, corte):
    """Comprueba el candado y devuelve (desde, corte). La primera carga fija desde; las siguientes lo conservan."""
    marca = Path(volumen) / control / MARCA
    confirmados = Path(volumen) / control / "commits"
    if not marca.exists() and confirmados.exists() and any(confirmados.iterdir()):
        raise RuntimeError("Este volumen tiene lotes de la base de SGH: los datos inventados no se cargan aquí.")

    general = Path(configuracion) / "docker" / MARCA
    if general.exists():
        desde = date.fromisoformat(json.loads(general.read_bytes())["desde"])
    else:
        desde = hoy - timedelta(days=30 * meses)
        general.parent.mkdir(parents=True, exist_ok=True)
        general.write_bytes(encode_json({"desde": desde.isoformat()}))

    anterior = json.loads(marca.read_bytes()).get("corte") if marca.exists() else None
    if corte <= desde or (anterior and corte < date.fromisoformat(anterior)):
        raise RuntimeError("El corte no puede ser anterior al de la última carga ni al inicio de los datos.")
    marca.parent.mkdir(parents=True, exist_ok=True)
    marca.write_bytes(encode_json({"desde": desde.isoformat(), "corte": corte.isoformat()}))
    return desde, corte


def leer(spark, nombre, desde, corte):
    """Ejecuta base.sql y el SQL del módulo y devuelve los registros como los entrega la base: foto y filas."""
    from pyspark.sql import functions as F

    spark.conf.set("spark.sql.session.timeZone", "UTC")
    spark.createDataFrame([(desde, corte)], "desde DATE, corte DATE").createOrReplaceTempView("g_parametros")
    for archivo in ("base.sql", f"{nombre}.sql"):
        texto = (AQUI / "sintetica" / archivo).read_text(encoding="utf-8")
        for sentencia in texto.split("-- COMMAND ----------"):
            spark.sql(sentencia.strip().rstrip(";"))

    registros = [{"snapshot_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%fZ")}]
    # Columnas que el SQL del módulo no llena: las de auditoría llevan un valor fijo y las demás van vacías.
    fijos = {"created_at": f"{desde - timedelta(days=60)}T13:00:00+00:00", "is_active": True}
    for entrada in contrato(nombre)["tables"]:
        tabla = spark.table(f"origen_{entrada['table']}")
        tipos = dict(tabla.dtypes)
        sobran = set(tipos) - set(entrada["columns"])
        if sobran:
            raise ValueError(f"{entrada['table']} trae columnas que SGH no tiene: {', '.join(sorted(sobran))}")
        columnas = []
        for columna, tipo in tipos.items():
            if tipo == "timestamp":
                valor = F.concat(F.date_format(columna, "yyyy-MM-dd'T'HH:mm:ss"), F.lit("+00:00"))
            elif tipo in ("int", "bigint", "smallint", "boolean", "string"):
                valor = F.col(columna)
            else:
                valor = F.col(columna).cast("string")
            columnas.append(valor.alias(columna))
        vacia = {columna: fijos.get(columna) for columna in entrada["columns"]}
        for fila in tabla.select(*columnas).collect():
            registros.append({"table": entrada["table"], "row": {**vacia, **fila.asDict()}})
    return registros


def atender(spark, volumen, control, modulo, run_id, meses=3, corte=None):
    """Responde el pedido run_id del módulo como lo haría el conector de la base."""
    nombre = "cirugia" if modulo == "centro_quirurgico" else modulo
    catalogo = Path(volumen).parts[2]
    hoy = (datetime.now(timezone.utc) - timedelta(hours=5)).date()
    corte = date.fromisoformat(corte) if corte else hoy
    desde, corte = preparar(volumen, control, f"/Volumes/{catalogo}/configuracion/ingesta", int(meses), hoy, corte)
    with tempfile.TemporaryDirectory() as estado:
        LOTES[nombre].process(
            CarpetaVolumen(volumen), estado, run_id, prefix=f"{control}/",
            reader=partial(leer, spark, nombre, desde, corte), secret=None,
        )
