"""Mide el asistente.

    python medir.py casos  <perfil> <warehouse> <resultados.jsonl> <casos.jsonl> [ids]   las respuestas, con un juez
    python medir.py manual <perfil> <warehouse> <resultados.jsonl>                        si encuentra los textos del manual
Cada caso: id, ruta, pregunta, comportamiento, esperado (lista de listas de ids), referencia, no_debe.
Aprueba con el 90 % de aciertos o más; si no, termina con error."""
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import sys
import time

AQUI = Path(__file__).parent
sys.path.insert(0, str(AQUI.parent / "app"))
from databricks.sdk import WorkspaceClient  # noqa: E402

from asistente import CONSULTAS, Asistente  # noqa: E402

CONSULTAS.update({n: (AQUI / "sql" / f"{n}.sql").read_text(encoding="utf-8") for n in ("valores", "preguntas")})
JUEZ = (AQUI / "juez.md").read_text(encoding="utf-8")
MODELO = os.environ.get("MODELO", "databricks-gpt-oss-120b")
BORRADOR = os.environ.get("BORRADOR", "")
MODELO_JUEZ = "databricks-gpt-oss-120b"
MINIMO = 0.9  # parte de las preguntas que debe acertar


def medir_caso(a: Asistente, juez: Asistente, caso: dict, valores: dict) -> dict:
    for marca, valor in valores.items():
        caso["referencia"] = caso["referencia"].replace(marca, valor)
    inicio = time.time()
    r = a.preguntar(caso["pregunta"])
    segundos = round(time.time() - inicio, 1)
    ids = {t["id"] for t in r["textos"]} | set(r.get("fuentes", []))
    texto = " ".join(t["texto"] for t in r["textos"])
    # Un límite fijo contesta sin buscar: no se le pide traer textos.
    faltan = [] if not r["textos"] else [q for q in caso["esperado"] if not any(
        i in ids or (i.startswith("PROD:") and f"({i[5:]})" in texto) for i in q)]
    juicio = juez.modelo_json(JUEZ, "\n\n".join([
        "TEXTOS: " + (" ".join(f"[{t['id']}] {t['texto']}" for t in r["textos"]) or "ninguno (la respuesta es un aviso fijo)"), f"Pregunta: {caso['pregunta']}",
        f"Esperado ({caso['comportamiento']}): {caso['referencia']}", f"No debe: {caso['no_debe'] or 'nada'}",
        f"RESPUESTA COMPLETA ({r['accion']}):\n{r['respuesta']}\nFIN DE LA RESPUESTA"]))
    return {**caso, "entendido": r.get("entendido"), "accion": r["accion"], "respuesta": r["respuesta"], "fuentes": r.get("fuentes", []),
            "textos": r["textos"], "faltan": faltan, "correcta": bool(juicio.get("correcta")), "motivo": juicio.get("motivo", ""), "segundos": segundos}


def medir_manual(a: Asistente, p: dict) -> dict:
    e = {"pregunta": p["pregunta"], "historia": []}
    e |= a.entender(e)
    e |= a.buscar(e) if "textos" not in e else {}
    texto = " ".join(t["texto"] for t in e["textos"]).lower()
    faltan = [q for q in json.loads(p["debe_aparecer"]) if not any(frase in texto for frase in q)]
    return {**p, "entendido": e["entendido"], "faltan": faltan, "correcta": not faltan, "motivo": "", "segundos": 0}


if __name__ == "__main__":
    modo, perfil, almacen, salida = sys.argv[1:5]
    cliente = WorkspaceClient(profile=perfil)
    a, juez = Asistente(cliente, almacen, MODELO, BORRADOR), Asistente(cliente, almacen, MODELO_JUEZ)
    if modo == "casos":
        casos = [json.loads(x) for x in Path(sys.argv[5]).read_text(encoding="utf-8").splitlines() if x]
        if len(sys.argv) > 6:
            casos = [c for c in casos if c["id"] in sys.argv[6].split(",")]
        valores = {v["marca"]: v["valor"] for v in a.consultar("valores")}
        tarea = lambda c: medir_caso(a, juez, c, valores)  # noqa: E731
    else:
        casos = a.consultar("preguntas")
        tarea = lambda c: medir_manual(a, c)  # noqa: E731

    def seguro(caso):
        try:
            return tarea(caso)
        except Exception as error:
            return {**caso, "accion": "error", "respuesta": "", "fuentes": [], "textos": [], "faltan": [], "correcta": False, "motivo": str(error)[:300], "segundos": 0}

    with ThreadPoolExecutor(4) as grupo:
        notas = list(grupo.map(seguro, casos))
    Path(salida).write_text("".join(json.dumps(n, ensure_ascii=False) + "\n" for n in notas), encoding="utf-8", newline="\n")
    print(json.dumps({"correctas": sum(n["correcta"] for n in notas), "casos": len(notas), "con_todo_lo_buscado": sum(not n["faltan"] for n in notas),
                      "segundos": round(sum(n["segundos"] for n in notas) / len(notas), 1)}))
    for n in notas:
        if not n["correcta"] or n["faltan"]:
            print(n["id"], "BIEN" if n["correcta"] else "MAL", n["pregunta"], "|", n["motivo"], "| FALTA", n["faltan"])
            if modo == "casos" and not n["correcta"]:
                print("     ", n["accion"], "(espera", n["comportamiento"] + ")", n["respuesta"][:500].replace("\n", " / "))
    aciertos = sum(n["correcta"] for n in notas) / len(notas)
    print(f"{aciertos:.0%} de aciertos:", "aprueba" if aciertos >= MINIMO else f"no llega al {MINIMO:.0%}")
    sys.exit(0 if aciertos >= MINIMO else 1)
