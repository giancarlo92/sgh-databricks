"""Deja listo GitHub Actions: las dos claves del despliegue y, si el repositorio es público, la rama main protegida.

Candado: la clave de una cuenta propia (con datos de la base) solo se guarda en un repositorio privado.

Lo corre una sola vez la persona dueña del repositorio y de la cuenta de Databricks. La clave dura 90 días y pasa directo de
Databricks a GitHub: no se muestra ni se guarda en el equipo. Para renovarla, se corre de nuevo.
    python scripts/configurar_github.py -p <perfil>
"""

import json
from pathlib import Path
import subprocess
import sys

DIAS = 90


def correr(*orden, entrada=None):
    salida = subprocess.run(orden, input=entrada, capture_output=True, text=True, encoding="utf-8")
    if salida.returncode:
        sys.exit(f"Falló «{' '.join(orden[:4])}»: {salida.stderr.strip()[:300]}")
    return salida.stdout


def github(metodo, ruta, cuerpo):
    correr("gh", "api", "-X", metodo, ruta, "--input", "-", entrada=json.dumps(cuerpo))


def main():
    if len(sys.argv) != 3 or sys.argv[1] != "-p":
        sys.exit("Uso: python scripts/configurar_github.py -p <perfil>")
    perfil = sys.argv[2]
    datos = json.loads(correr("gh", "repo", "view", "--json", "nameWithOwner,visibility"))
    repo, publico = datos["nameWithOwner"], datos["visibility"] != "PRIVATE"
    cuenta = json.loads(correr("databricks", "auth", "describe", "-p", perfil, "-o", "json"))["details"]["host"]
    lista = Path.home() / ".sgh-cuentas-propias"
    propia = lista.exists() and cuenta.removeprefix("https://").rstrip("/") in lista.read_text(encoding="utf-8").split()
    if propia and publico:
        sys.exit("Esta cuenta tiene datos de la base: su clave solo se guarda en un repositorio privado. No se cambió nada.")
    print(f"Repositorio: {repo} ({'público' if publico else 'privado'})\nCuenta de Databricks: {cuenta}")
    if input("¿Son correctos? Escribe SI para continuar: ").strip().upper() != "SI":
        sys.exit("No se cambió nada.")

    correr("gh", "secret", "set", "DATABRICKS_HOST", "-R", repo, entrada=cuenta)
    clave = json.loads(correr("databricks", "tokens", "create", "--comment", f"GitHub Actions {repo}",
                              "--lifetime-seconds", str(DIAS * 86400), "-p", perfil, "-o", "json"))["token_value"]
    correr("gh", "secret", "set", "DATABRICKS_TOKEN", "-R", repo, entrada=clave)
    print(f"Claves guardadas en GitHub. La de Databricks vence en {DIAS} días.")

    github("PUT", f"repos/{repo}/actions/permissions/workflow",
           {"default_workflow_permissions": "read", "can_approve_pull_request_reviews": False})
    if publico:  # GitHub gratis no permite proteger ramas en repositorios privados.
        github("PUT", f"repos/{repo}/branches/main/protection",
               {"required_status_checks": {"strict": True, "contexts": ["validar"]}, "enforce_admins": False,
                "required_pull_request_reviews": None, "restrictions": None, "allow_force_pushes": False, "allow_deletions": False})
        github("PUT", f"repos/{repo}/actions/permissions/fork-pr-contributor-approval",
               {"approval_policy": "all_external_contributors"})
    correr("gh", "variable", "set", "SGH_CUENTA_PROPIA", "-R", repo, "--body", "si" if propia else "no")
    correr("gh", "variable", "set", "SGH_LISTO", "-R", repo, "--body", "si")
    correr("gh", "workflow", "run", "desplegar.yml", "-R", repo, "--ref", "main")
    print("Primer despliegue pedido a GitHub.")
    print("Listo. Cada cambio se valida en su pull request y se despliega al entrar a main.")


main()
