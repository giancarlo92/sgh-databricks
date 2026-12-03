"""Conector de SGH: atiende los pedidos de lectura que los Jobs de Bronze dejan en los volúmenes de ingesta.

Cada módulo tiene su volumen `/Volumes/<catálogo>/<esquema>/ingesta`. El Job escribe un pedido en `docker/requests`,
el conector lee la base de SGH con `SGH_SOURCE_READER` y publica el lote y su recibo.
"""

from functools import partial
import json
import logging
import os
from pathlib import Path
import re
import subprocess
import time

import admission
import economy
from projected import MODULES
import scheduling
from transport import FilesError, RetryableError, Volume


REQUEST_NAME = re.compile(r"([0-9]+)\.json")
PREFIX = "docker/"
LOG = logging.getLogger("sgh-connector")
SOURCE_MODULES = ("admision", "agendamiento_medico", "economia", *MODULES)


def read_source(module):
    if module not in SOURCE_MODULES:
        raise ValueError("Source reader does not support this module")
    command = [os.environ["SGH_SOURCE_READER"], module]
    try:
        read = subprocess.run(command, capture_output=True, timeout=25, check=False)
    except subprocess.TimeoutExpired as exc:
        raise RetryableError("PostgreSQL read timed out") from exc
    if read.returncode == 2 or re.search(rb"\b(?:40001|57014|57P01)\b", read.stderr):
        raise RetryableError(f"PostgreSQL read failed temporarily (exit {read.returncode})")
    if read.returncode:
        raise ValueError(f"PostgreSQL reader failed (exit {read.returncode})")
    return [json.loads(line) for line in read.stdout.splitlines() if line.strip()]


def poll_volume(volume, prefix, handler):
    try:
        pending = volume.list_names(f"{prefix}requests") - volume.list_names(f"{prefix}results")
        for filename in sorted(pending):
            match = REQUEST_NAME.fullmatch(filename)
            if match:
                handler(match.group(1))
    except FilesError as exc:
        if exc.status != 404:
            LOG.warning("Worker will check %s again: %s", volume.path, exc)
    except (RetryableError, OSError, ValueError) as exc:
        LOG.warning("Worker will check %s again: %s", volume.path, exc)


def main():
    logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
    credentials = Path(os.environ["CREDENTIALS_DIRECTORY"])
    token = (credentials / "databricks-token").read_text().strip()
    host = os.environ["SGH_DATABRICKS_HOST"]
    state = Path(os.environ["STATE_DIRECTORY"])
    catalog = os.environ["SGH_BRONZE_CATALOG"]
    if not re.fullmatch(r"[a-z_][a-z0-9_]*", catalog):
        raise ValueError("Invalid SGH Bronze catalog")

    # Los datos viajan completos y sin seudónimos: el enmascaramiento se aplica en Databricks.
    targets = []
    batches = [admission.BATCH, scheduling.BATCH, economy.BATCH, *(batch for batch, _ in MODULES.values())]
    for batch in batches:
        schema = "centro_quirurgico" if batch.name == "cirugia" else batch.name
        volume = Volume(host, f"/Volumes/{catalog}/{schema}/ingesta", token)
        route = f"{PREFIX}agendamiento_medico/" if batch is scheduling.BATCH else PREFIX
        module_state = state / batch.name
        module_state.mkdir(exist_ok=True)
        handler = partial(
            batch.process, volume, module_state, prefix=route,
            reader=partial(read_source, batch.name), secret=None,
        )
        targets.append((volume, route, handler))

    LOG.info("Worker ready for %s", ", ".join(f"{volume.path}/{route}" for volume, route, _ in targets))
    while True:
        for volume, route, handler in targets:
            poll_volume(volume, route, handler)
        time.sleep(4)


if __name__ == "__main__":
    main()
