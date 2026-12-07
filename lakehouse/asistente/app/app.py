"""Página para conversar con el asistente. Solo entra quien tiene un rol."""
import os

import streamlit as st
from databricks.sdk import WorkspaceClient

from asistente import Asistente

st.set_page_config(page_title="Asistente SGH", page_icon="👁️")


@st.cache_resource
def crear() -> Asistente:
    return Asistente(WorkspaceClient(), os.environ["DATABRICKS_WAREHOUSE_ID"], os.environ["MODELO"], os.environ.get("BORRADOR", ""))


@st.cache_data(ttl=300)
def puede(correo: str) -> bool:
    return bool(correo) and crear().consultar("acceso", correo=correo)[0]["puede"] == "true"


st.title("Asistente SGH")
st.caption("Pregunte por productos, servicios, normas, precios, existencias o cómo usar SGH. Las normas y las fichas son de prueba.")

if not puede(st.context.headers.get("X-Forwarded-Email", "")):
    st.error("Su usuario no tiene un rol. Pídalo al administrador.")
    st.stop()

mensajes = st.session_state.setdefault("mensajes", [])
for m in mensajes:
    with st.chat_message("user" if m["quien"] == "persona" else "assistant"):
        st.write(m["texto"])
        if m.get("fuentes"):
            st.caption("Fuentes: " + ", ".join(m["fuentes"]))

if pregunta := st.chat_input("Escriba su pregunta"):
    st.chat_message("user").write(pregunta)
    with st.chat_message("assistant"):
        with st.spinner("Buscando…"):
            try:
                r = crear().preguntar(pregunta, mensajes)
                texto, fuentes = r["respuesta"], r.get("fuentes", [])
            except Exception:
                texto, fuentes = "No pude responder ahora. Intente otra vez en un minuto.", []
        st.write(texto)
        if fuentes:
            st.caption("Fuentes: " + ", ".join(fuentes))
    mensajes += [{"quien": "persona", "texto": pregunta}, {"quien": "asistente", "texto": texto, "fuentes": fuentes}]
