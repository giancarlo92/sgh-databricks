"""Puntúa con Ragas las respuestas que guardó medir.py y lo anota todo en MLflow.

    python puntuar.py <perfil> <modelo> <resultados.jsonl> [<resultados_manual.jsonl>]
Dos notas de 0 a 1: fidelidad (lo que dice está en los textos) y hechos (dice los hechos de la respuesta esperada)."""
import asyncio
import json
from pathlib import Path
import sys

import mlflow
from databricks.sdk import WorkspaceClient
from openai import AsyncOpenAI
from ragas.llms import llm_factory
from ragas.metrics.collections import FactualCorrectness, Faithfulness

JUEZ = "databricks-gpt-oss-120b"
perfil, modelo, archivo, *manual = sys.argv[1:]
leer = lambda a: [json.loads(x) for x in Path(a).read_text(encoding="utf-8").splitlines() if x]  # noqa: E731
notas = leer(archivo)
w = WorkspaceClient(profile=perfil)


def llm():
    clave = w.config.authenticate()["Authorization"].removeprefix("Bearer ")
    return llm_factory(JUEZ, client=AsyncOpenAI(base_url=f"{w.config.host}/serving-endpoints", api_key=clave, max_retries=8), max_tokens=6000)


async def nota(turno, metrica, **datos):
    async with turno:
        for _ in range(3):
            try:
                return float((await metrica.ascore(**datos)).value)
            except Exception as error:
                falla = str(error)[:150]
                await asyncio.sleep(10)
        print("sin nota:", falla)
        return None


async def puntuar():
    turno, juez = asyncio.Semaphore(3), llm()
    fiel, hechos = Faithfulness(llm=juez), FactualCorrectness(llm=juez, mode="recall")
    # Una respuesta fija no sale de los textos: no se le mide la fidelidad. Los hechos, solo a las que responden.
    con_textos = [n for n in notas if n["textos"] and n["accion"] in ("responde", "pregunta")]
    f = await asyncio.gather(*(nota(turno, fiel, user_input=n["pregunta"], response=n["respuesta"],
                                    retrieved_contexts=[t["texto"] for t in n["textos"]]) for n in con_textos))
    h = await asyncio.gather(*(nota(turno, hechos, response=n["respuesta"], reference=n["referencia"]) for n in con_textos))
    for n, x, y in zip(con_textos, f, h):
        n |= {"fidelidad": x, "hechos": y}


asyncio.run(puntuar())
media = lambda clave: round(sum(v) / len(v), 3) if (v := [n[clave] for n in notas if n.get(clave) is not None]) else 0  # noqa: E731
medidas = {"correctas": sum(n["correcta"] for n in notas), "casos": len(notas), "con_todo_lo_buscado": sum(not n["faltan"] for n in notas),
           "fidelidad": media("fidelidad"), "hechos": media("hechos"), "medidas_por_ragas": sum(n.get("fidelidad") is not None for n in notas),
           "segundos": media("segundos")}
if manual:
    m = leer(manual[0])
    medidas |= {"manual_encontradas": sum(n["correcta"] for n in m), "manual_preguntas": len(m)}
print(json.dumps(medidas, ensure_ascii=False))
for n in sorted((n for n in notas if n.get("fidelidad") is not None), key=lambda n: n["fidelidad"])[:8]:
    print(n["id"], "fidelidad", round(n["fidelidad"], 2), "hechos", n["hechos"], n["pregunta"])

mlflow.set_tracking_uri(f"databricks://{perfil}")
mlflow.set_experiment(f"/Users/{w.current_user.me().user_name}/sgh-asistente")
with mlflow.start_run(run_name=modelo):
    mlflow.log_params({"modelo": modelo, "juez": JUEZ})
    mlflow.log_metrics(medidas)
    mlflow.log_table({k: [str(n.get(k, "")) for n in notas] for k in ("id", "ruta", "pregunta", "accion", "comportamiento", "respuesta", "fuentes",
                      "correcta", "motivo", "fidelidad", "hechos", "segundos")}, "respuestas.json")
