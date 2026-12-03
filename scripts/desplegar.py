"""Despliega SGH Databricks completo en una cuenta: candado, catálogos, grupos y el despliegue.

Elige solo de dónde salen los datos:
- Cuenta propia (su dirección está en el archivo .sgh-cuentas-propias de la carpeta personal): la base de SGH.
- Cualquier otra cuenta: datos inventados.

Se puede repetir sin daño.
    python scripts/desplegar.py -p <perfil>
    python scripts/desplegar.py -p <perfil> --revisar    # solo lee: dice si el candado deja desplegar
    python scripts/desplegar.py -p <perfil> --validar    # solo lee: valida el despliegue
    python scripts/desplegar.py -p <perfil> --cargar     # despliega, hace la carga completa, las métricas y Genie
Sin -p usa DATABRICKS_HOST y DATABRICKS_TOKEN (así lo corre GitHub Actions).
"""

import json
import os
from pathlib import Path
import subprocess
import sys
import time

RAIZ = Path(__file__).resolve().parents[1]
WAREHOUSE = "Serverless Starter Warehouse"
CUENTAS_PROPIAS = Path.home() / ".sgh-cuentas-propias"
GRUPOS = ("sgh_gerencia", "sgh_clinico", "sgh_caja_farmacia", "sgh_analista")
ARGUMENTOS = sys.argv[1:]
PERFIL = ARGUMENTOS[:2] if ARGUMENTOS[:1] == ["-p"] else []


def api(metodo, ruta, cuerpo=None):
    orden = ["databricks", "api", metodo, ruta, *PERFIL]
    if cuerpo is not None:
        orden += ["--json", json.dumps(cuerpo)]
    salida = subprocess.run(orden, capture_output=True, text=True, encoding="utf-8")
    if salida.returncode:
        raise SystemExit(f"Databricks rechazó {ruta}: {salida.stderr.strip()[:300]}")
    return json.loads(salida.stdout or "{}")


def direccion():
    """Dirección de la cuenta, sin https."""
    host = os.environ.get("DATABRICKS_HOST", "")
    if PERFIL:
        salida = subprocess.run(["databricks", "auth", "describe", *PERFIL, "-o", "json"], capture_output=True, text=True, encoding="utf-8")
        host = json.loads(salida.stdout)["details"]["host"] if salida.returncode == 0 else ""
    if not host:
        raise SystemExit("No se pudo leer la dirección de la cuenta.")
    return host.removeprefix("https://").rstrip("/")


def elegir_destino():
    propias = CUENTAS_PROPIAS.read_text(encoding="utf-8").split() if CUENTAS_PROPIAS.exists() else []
    return "base" if direccion() in propias else "sintetico"


def ocultar():
    """Los registros de GitHub son públicos: tapa la dirección de la cuenta y el correo de quien despliega."""
    cuenta = direccion()
    usuario = api("get", "/api/2.0/preview/scim/v2/Me")
    for dato in (cuenta, cuenta.split(".")[0], usuario["userName"], usuario["userName"].split("@")[0], usuario["id"]):
        if dato:
            print(f"::add-mask::{dato}", flush=True)


def candado(destino):
    """Se detiene si la cuenta ya tiene SGH desplegado de otra forma o con la otra fuente de datos."""
    for job in api("get", "/api/2.1/jobs/list?name=SGH%20-%20Ingesta%20bronze.admision&limit=5").get("jobs", []):
        origen = job["settings"].get("deployment", {}).get("metadata_file_path", "")
        if f"/.bundle/sgh-databricks/{destino}/" not in origen:
            raise SystemExit("Esta cuenta ya tiene SGH desplegado de otra forma. No se despliega nada.")


def sql(sentencia, warehouse):
    r = api("post", "/api/2.0/sql/statements", {"warehouse_id": warehouse, "statement": sentencia, "wait_timeout": "50s"})
    while r["status"]["state"] in ("PENDING", "RUNNING"):
        time.sleep(3)
        r = api("get", f"/api/2.0/sql/statements/{r['statement_id']}")
    if r["status"]["state"] != "SUCCEEDED":
        raise SystemExit(f"No se pudieron crear los catálogos: {r['status'].get('error', {}).get('message', '')[:300]}")


def gold_listo():
    tabla = "/api/2.1/unity-catalog/tables/gold.agendamiento_medico.metricas_citas/exists"
    return api("get", tabla).get("table_exists", False)


def desplegar(destino):
    orden = ["databricks", "bundle", "deploy", "-t", destino, *PERFIL]
    if not gold_listo():
        # Genie no se puede crear sin sus tablas: la primera vez se despliega lo demás y Genie entra tras la carga.
        definicion = subprocess.run(["databricks", "bundle", "validate", "-t", destino, "-o", "json", *PERFIL],
                                    cwd=RAIZ, capture_output=True, text=True, encoding="utf-8")
        recursos = json.loads(definicion.stdout)["resources"]
        orden += ["--select", ",".join(f"{tipo}.{nombre}" for tipo, grupo in recursos.items() if tipo != "genie_spaces"
                                       for nombre in grupo)]
        print("Primera vez: Genie se despliega después de la carga completa y de SGH - Métricas gold.", flush=True)
    if subprocess.run(orden, cwd=RAIZ, env={**os.environ, "SGH_CANDADO": "revisado"}).returncode:
        raise SystemExit("El despliegue falló.")


def ejecutar(job, destino):
    print(f"Ejecutando {job}.", flush=True)
    if subprocess.run(["databricks", "bundle", "run", job, "-t", destino, *PERFIL], cwd=RAIZ).returncode:
        raise SystemExit(f"{job} no terminó bien. El detalle está en Databricks.")


def main():
    if "--exigir" in ARGUMENTOS:  # Lo llama databricks.yml: nadie despliega sin pasar por el candado.
        if os.environ.get("SGH_CANDADO") != "revisado":
            raise SystemExit("Despliega con: python scripts/desplegar.py -p <perfil>")
        return
    if os.environ.get("GITHUB_ACTIONS"):
        ocultar()
    destino = elegir_destino()
    candado(destino)
    if "--validar" in ARGUMENTOS:
        raise SystemExit(subprocess.run(["databricks", "bundle", "validate", "-t", destino, *PERFIL], cwd=RAIZ).returncode)
    if "--revisar" in ARGUMENTOS:
        print(f"El candado deja desplegar en esta cuenta. Destino: {destino}.")
        return
    warehouses = {w["name"]: w["id"] for w in api("get", "/api/2.0/sql/warehouses").get("warehouses", [])}
    if WAREHOUSE not in warehouses:
        raise SystemExit(f"Falta el SQL warehouse «{WAREHOUSE}», que trae Free Edition.")
    sql((RAIZ / "lakehouse" / "preparar_catalogos.sql").read_text(encoding="utf-8"), warehouses[WAREHOUSE])
    existentes = {g["displayName"] for g in api("get", "/api/2.0/preview/scim/v2/Groups?attributes=displayName").get("Resources", [])}
    for grupo in GRUPOS:
        if grupo not in existentes:
            api("post", "/api/2.0/preview/scim/v2/Groups", {"displayName": grupo})
    print(f"Cuenta lista: candado revisado, catálogos y grupos creados. Destino: {destino}.", flush=True)
    desplegar(destino)
    if "--cargar" in ARGUMENTOS:
        ejecutar("carga_completa", destino)
        ejecutar("metricas", destino)
        desplegar(destino)  # Con Gold listo, entra Genie.


main()
