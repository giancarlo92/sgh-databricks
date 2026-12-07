# Databricks notebook source
# MAGIC %md
# MAGIC # SGH · Buscadores del asistente
# MAGIC
# MAGIC Crea el buscador de cada tabla si no existe y lo pone al día. Van uno por uno: Free Edition solo permite
# MAGIC actualizar un buscador a la vez.

# COMMAND ----------

import time

from databricks.sdk import WorkspaceClient
from databricks.sdk.errors import BadRequest, NotFound
from databricks.sdk.service import vectorsearch as vs

w = WorkspaceClient()
SERVIDOR, MODELO = "sgh-asistente", "databricks-qwen3-embedding-0-6b"
COLUMNAS = {
    "manual": ["id", "modulo", "titulo", "texto_buscar", "texto_responder", "version_web"],
    "textos": ["id", "tipo", "titulo", "texto_buscar", "texto_responder", "fuente"],
    "productos": ["id", "titulo", "texto_buscar", "texto_responder", "fuente"],
}

# COMMAND ----------

try:
    w.vector_search_endpoints.get_endpoint(SERVIDOR)
except NotFound:
    w.vector_search_endpoints.create_endpoint_and_wait(SERVIDOR, vs.EndpointType.STANDARD)


def listo(nombre: str):
    """Espera a que el buscador esté listo. En una cuenta nueva, el servidor tarda unos 20 minutos en tener cómputo."""
    for _ in range(240):
        try:
            indice = w.vector_search_indexes.get_index(nombre)
            if indice.status and indice.status.ready:
                return indice
        except BadRequest:  # "is not ready" mientras se prepara
            pass
        time.sleep(15)
    raise TimeoutError(f"El buscador {nombre} no quedó listo")


def esperar(tabla: str, pipeline: str) -> None:
    """Espera a que termine la última actualización del buscador."""
    for _ in range(120):
        estado = w.pipelines.get(pipeline).latest_updates[0].state.value
        if estado == "COMPLETED":
            return
        if estado in ("FAILED", "CANCELED"):
            raise RuntimeError(f"El buscador de {tabla} no se pudo actualizar: {estado}")
        time.sleep(15)
    raise TimeoutError(f"El buscador de {tabla} no terminó")


for tabla, columnas in COLUMNAS.items():
    nombre = f"gold.asistente.{tabla}_indice"
    try:
        indice = listo(nombre)  # NotFound si todavía no existe
        w.vector_search_indexes.sync_index(nombre)
    except NotFound:  # al crearse, se llena solo
        w.vector_search_indexes.create_index(
            name=nombre, endpoint_name=SERVIDOR, primary_key="id", index_type=vs.VectorIndexType.DELTA_SYNC,
            delta_sync_index_spec=vs.DeltaSyncVectorIndexSpecRequest(
                source_table=f"gold.asistente.{tabla}", pipeline_type=vs.PipelineType.TRIGGERED, columns_to_sync=columnas,
                embedding_source_columns=[vs.EmbeddingSourceColumn(name="texto_buscar", embedding_model_endpoint_name=MODELO)]))
        indice = listo(nombre)
    time.sleep(40)  # la actualización tarda unos segundos en aparecer
    esperar(tabla, indice.delta_sync_index_spec.pipeline_id)
    print(nombre, "al día")
