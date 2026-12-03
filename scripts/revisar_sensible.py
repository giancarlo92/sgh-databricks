"""Busca datos sensibles en los archivos de Git y se detiene si encuentra alguno. Lo corre GitHub en cada cambio.

Nunca muestra el dato: solo el archivo, la línea y qué tipo de dato es.
    python scripts/revisar_sensible.py
"""

from pathlib import Path
import re
import subprocess
import sys

RAIZ = Path(__file__).resolve().parents[1]
PATRONES = {
    "clave de Databricks": r"\bdapi[0-9a-f]{30,}",
    "clave de GitHub": r"\bgh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}",
    "clave privada": r"-----BEGIN [A-Z ]*PRIVATE KEY-----",
    "token JWT": r"\beyJ[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{15,}",
    "cadena de conexión": r"\b(?:postgres(?:ql)?|mysql|mongodb)(?:\+\w+)?://[^\s'\"{]+:[^\s'\"{]+@",
    "cuenta de Databricks": r"\bdbc-[0-9a-f]{8}-[0-9a-f]{4}\b",
    "correo": r"\b[\w.+-]+@(?!example\.|ejemplo\.|correo\.test|sgh\.test)[\w-]+\.[A-Za-z]{2,}(?:\.[A-Za-z]{2,})?\b",
    "dirección IP": r"\b(?!127\.0\.0\.1|0\.0\.0\.0)(?:\d{1,3}\.){3}\d{1,3}\b",
    "carpeta personal": r"[A-Z]:\+Users\+\w+|/Users/[\w.]+@|/home/\w+/",
}


def archivos():
    salida = subprocess.run(["git", "ls-files", "-z"], cwd=RAIZ, capture_output=True, text=True, encoding="utf-8")
    return [RAIZ / nombre for nombre in salida.stdout.split("\0") if nombre]


def main():
    hallazgos = []
    for archivo in archivos():
        try:
            texto = archivo.read_text(encoding="utf-8")
        except (UnicodeDecodeError, FileNotFoundError):
            continue
        for tipo, patron in PATRONES.items():
            for hallazgo in re.finditer(patron, texto):
                linea = texto.count("\n", 0, hallazgo.start()) + 1
                hallazgos.append(f"{archivo.relative_to(RAIZ).as_posix()}:{linea}: {tipo}")
    if hallazgos:
        sys.exit("Hay datos sensibles:\n" + "\n".join(hallazgos))
    print("Sin datos sensibles.")


main()
