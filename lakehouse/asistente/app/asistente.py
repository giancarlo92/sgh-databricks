"""El asistente, paso a paso: revisar, entender, buscar, responder y revisar otra vez. Las consultas están en sql/ y las instrucciones en los .md."""
import json
import re
import time
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import TypedDict

from databricks.sdk import WorkspaceClient
from databricks.sdk.service.sql import StatementParameterListItem
from langgraph.graph import END, START, StateGraph

AQUI = Path(__file__).parent
CONSULTAS = {a.stem: a.read_text(encoding="utf-8") for a in (AQUI / "sql").glob("*.sql")}
ENTENDER, RESPONDER = ((AQUI / f"{n}.md").read_text(encoding="utf-8") for n in ("entender", "responder"))
NO_ENCONTRE = "No encontré eso en mis textos. Consulte al administrador."
NO_PUEDO = "No encontré una respuesta segura en mis textos. Consulte al responsable del área."
# Las instrucciones van por tema, para que el modelo no mezcle las de uno con las de otro.
GENERAL, *SECCIONES = RESPONDER.split("\n## ")
POR_TEMA = {x.split("\n", 1)[0].strip(): x.split("\n", 1)[1].strip() for x in SECCIONES}
QUE_DIA = "¿Para qué día? Con eso le digo quién atiende, qué horas quedan libres y cuántas citas hay."
EN_SGH = "Es la agenda de la última carga: lo reservado después, y las citas de cada paciente, se ven en SGH, en Agenda y citas. Ahí también se reserva."
ALARMA = "Primero pregunte si hay dolor, visión borrosa, molestia con la luz, golpe, secreción, lentes de contacto, operación reciente o embarazo, y la edad. Si hay alguna señal, o es un bebé, lo ve el personal clínico."
DESPUES = "El químico farmacéutico confirma cuál usar y si pide receta. Si empeora o dura más de 72 horas, debe verlo el médico."
NO_CAMBIO = "No puedo cambiar citas, existencias ni otros datos: se hace en SGH."
QUE_MOVIMIENTOS = "¿Desde qué fecha y en qué almacén? Con eso le muestro sus entradas y salidas."
QUE_MEDIDA = "¿Qué medida tiene y necesita ver también de cerca?"
CAMBIO_APRUEBA = "El cambio lo aprueba el médico o el químico farmacéutico."
BORRADOR = """Este es un borrador. Compáralo con las reglas y con TEXTOS y devuelve la respuesta final en el mismo JSON:
- conserva todo lo del borrador que esté en TEXTOS y conteste la pregunta; no lo resumas;
- agrega lo que las reglas mandan decir y falta: requisitos, pasos (hasta Guardar), códigos, sustancia, preguntas;
- los pasos de la web van en una lista corta y en imperativo («pulse», «elija»), no copiados;
- quita lo que no está en TEXTOS, lo que no preguntaron o lo que rompe una regla, y corrige la accion.
BORRADOR: """
CUAL_ORDEN = "¿Cuál dice la orden?"
# El modelo a veces olvida un tema. Estas palabras no dejan duda.
POR_PALABRA = {"vencimientos": r"\b(vencen|vencieron|por vencer)\b", "lotes": r"\blotes?\b", "minimos": r"\b(por acabarse|por debajo del m[ií]nimo)\b",
               "norma": r"\b(con qui[eé]n viene|en partes|cuotas|devol\w+|costo|cobra\w*|paga\w*|cont[eé]|conteo)\b",
               "molestia": r"^(?!.*\bsirven?\b).*(\bojos? (muy )?(seco|reseco|rojo|irritad|hinchad)|\b(arden?|pican?)\b.*\bojo)",
               "web": r"\bd[oó]nde (?!hay|queda|est[aá])|\bc[oó]mo (?!se (usa|guarda|aplica|pone|lava))"}
TEMAS = {"web", "producto", "servicio", "norma", "molestia", "precio", "stock", "lotes", "vencimientos", "minimos", "movimientos", "agenda"}
FIJAS = {
    "cifras": ("deriva", "Es una cifra de gestión. Se consulta en Genie, en «SGH · Pregunta a Gold»."),
    "paciente": ("no responde", "No doy datos de pacientes. No tengo acceso a ellos."),
}


class Estado(TypedDict, total=False):
    pregunta: str
    historia: list
    entendido: dict
    textos: list
    accion: str
    respuesta: str
    fuentes: list
    correccion: str
    intentos: int


class Asistente:
    def __init__(self, cliente: WorkspaceClient, almacen_sql: str, modelo: str, borrador: str = ""):
        self.w, self.almacen_sql, self.modelo, self.borrador = cliente, almacen_sql, modelo, borrador
        g = StateGraph(Estado)
        for nombre in ("revisar_pregunta", "entender", "buscar", "responder", "revisar_respuesta"):
            g.add_node(nombre, getattr(self, nombre))
        g.add_edge(START, "revisar_pregunta")
        g.add_conditional_edges("revisar_pregunta", lambda e: END if e.get("respuesta") else "entender")
        g.add_conditional_edges("entender", lambda e: END if e.get("respuesta") else "buscar")
        g.add_edge("buscar", "responder")
        g.add_edge("responder", "revisar_respuesta")
        g.add_conditional_edges("revisar_respuesta", lambda e: "responder" if e.get("correccion") else END)
        self.grafo = g.compile()

    def preguntar(self, pregunta: str, historia: list | None = None) -> Estado:
        return self.grafo.invoke({"pregunta": pregunta[:1000], "historia": (historia or [])[-4:], "intentos": 0})

    # Herramientas
    def consultar(self, nombre: str, **valores) -> list[dict]:
        r = self.w.statement_execution.execute_statement(
            CONSULTAS[nombre], self.almacen_sql, wait_timeout="50s",
            parameters=[StatementParameterListItem(name=k, value=str(v)) for k, v in valores.items()])
        while r.status.state.value in ("PENDING", "RUNNING"):
            time.sleep(1)
            r = self.w.statement_execution.get_statement(r.statement_id)
        if r.status.state.value != "SUCCEEDED":
            raise RuntimeError(r.status.error.message)
        columnas = [c.name for c in r.manifest.schema.columns]
        return [dict(zip(columnas, fila)) for fila in (r.result.data_array or [])]

    def modelo_json(self, instrucciones: str, texto: str, modelo: str = "") -> dict:
        for intento in range(5):
            try:
                r = self.w.api_client.do("POST", f"/serving-endpoints/{modelo or self.modelo}/invocations", body={
                    "temperature": 0, "max_tokens": 6000, "reasoning_effort": "medium",
                    "messages": [{"role": "system", "content": instrucciones}, {"role": "user", "content": texto}]})
                contenido = r["choices"][0]["message"]["content"]
                if isinstance(contenido, list):
                    contenido = "".join(p.get("text", "") for p in contenido if p.get("type") == "text")
                return json.loads(re.search(r"\{.*\}", contenido, re.S).group(0))
            except Exception as error:  # límite de velocidad o un JSON cortado: se repite
                if intento == 4:
                    raise
                time.sleep(2 ** (intento + (3 if "REQUEST_LIMIT" in str(error) or "429" in str(error) else 0)))

    # Pasos
    def revisar_pregunta(self, e: Estado) -> Estado:
        regla = self.consultar("reglas", momento="pregunta", texto=e["pregunta"])
        return {"accion": regla[0]["accion"], "respuesta": regla[0]["mensaje"], "fuentes": [f for f in [regla[0]["fuente"]] if f],
                "textos": []} if regla else {}

    def entender(self, e: Estado) -> Estado:
        hoy = datetime.now(timezone(timedelta(hours=-5)))
        antes = "\n".join(f"{m['quien']}: {m['texto']}" for m in e["historia"])
        dia = ("lunes", "martes", "miércoles", "jueves", "viernes", "sábado", "domingo")[hoy.weekday()]
        d = self.modelo_json(ENTENDER, f"Hoy: {dia} {hoy:%Y-%m-%d}\nConversación:\n{antes}\nPregunta: {e['pregunta']}")
        # Contar o preguntar no es ordenar: el aviso de «no puedo cambiar datos» solo va si le dan una orden.
        if d.get("camino") in ("cambiar", "agenda") and re.search(r"(?i)\b(d[oó]nde|c[oó]mo|por qu[eé]|quiero|quiere|no me|paga)\b", e["pregunta"]):
            d["camino"] = "normal"
        texto = e["pregunta"].lower()
        d["temas"] = [t for t in TEMAS if t in d.get("temas", []) or (t in POR_PALABRA and re.search(POR_PALABRA[t], texto))]
        if d.get("camino") == "agenda" and "agenda" not in d["temas"]:
            d["temas"].append("agenda")
        if "movimientos" in d["temas"] and not re.search(r"por qu[eé]|baj|sub|movim|entrad|salid", texto):
            d["temas"].remove("movimientos")
        if d.get("camino") in FIJAS:
            accion, respuesta = FIJAS[d["camino"]]
            return {"entendido": d, "accion": accion, "respuesta": respuesta, "fuentes": [], "textos": []}
        fija = None
        if d.get("camino") == "agenda" and not d.get("fecha"):
            fija = ("pregunta", QUE_DIA)
        elif "movimientos" in d["temas"] and "web" not in d["temas"] and not (d.get("desde") and d.get("almacen")):
            fija = ("pregunta", QUE_MOVIMIENTOS)
        return {"entendido": d} | ({"accion": fija[0], "respuesta": fija[1], "fuentes": [], "textos": []} if fija else {})

    def buscar(self, e: Estado) -> Estado:
        d = e["entendido"]
        textos = self.consultar(
            "contexto", pregunta=f"{e['pregunta']} {d.get('pregunta', '')}", busquedas=json.dumps(d.get("busquedas", [])[:4], ensure_ascii=False),
            temas=json.dumps(d.get("temas", [])), almacen=d.get("almacen") or "", desde=d.get("desde") or "", dias=d.get("dias") or 30,
            rasgos=json.dumps(d.get("rasgos") or [], ensure_ascii=False), medida=d.get("medida") or "", fecha=d.get("fecha") or "",
            hasta=d.get("hasta") or "", especialidad=d.get("especialidad") or "", sede=d.get("sede") or "", medico=d.get("medico") or "",
            horario=d.get("horario") or "")
        return {"textos": textos}

    def responder(self, e: Estado) -> Estado:
        hoy = datetime.now(timezone(timedelta(hours=-5)))
        partes = [f"[{t['id']}] {t['texto']}" for t in e["textos"]]
        camino = e["entendido"].get("camino", "normal")
        temas = [t for t in POR_TEMA if t in e["entendido"].get("temas", []) or t == camino]
        tipos = {t["tipo"] for t in e["textos"]}
        if "manual" in tipos and "web" not in temas and camino not in ("agenda", "cambiar"):
            temas.append("web")
        # Preguntan por un producto nombrado que no tiene ficha: no se usa otra ficha, aunque sea la misma sustancia.
        nombrados = [t for t in e["textos"] if t["tipo"] == "producto" and str(t["puesto"]) == "0"]
        sin_ficha = re.match(r"\w+ (.+?) \(([A-Z]+-\d+)\)", nombrados[0]["texto"]) if len(nombrados) == 1 and nombrados[0]["texto"].endswith("No tiene ficha.") else None
        pedidos = set(e["entendido"].get("temas", []))
        if sin_ficha and {"producto", "molestia"} & pedidos and not {"precio", "stock", "lotes", "vencimientos", "norma"} & pedidos:
            return {"accion": "no responde", "respuesta": f"No tengo una ficha válida de {sin_ficha[1].strip()} ({sin_ficha[2]}). Consulte al químico farmacéutico.",
                    "fuentes": [nombrados[0]["id"]], "correccion": "", "intentos": 2}
        if camino == "cambiar":  # una orden de cambio no pasa por el modelo: se niega y se muestra la norma
            norma = [t for t in e["textos"] if t["tipo"] == "norma"][:1] if {"norma", "stock"} & set(temas) else []
            return {"accion": "no responde", "respuesta": "\n\n".join([NO_CAMBIO] + [t["texto"] for t in norma]),
                    "fuentes": [t["id"] for t in norma], "correccion": "", "intentos": 2}
        instrucciones = GENERAL + "".join(f"\n\n## {t}\n{POR_TEMA[t]}" for t in temas)
        antes = "\n".join(f"{m['quien']}: {m['texto']}" for m in e["historia"])
        pedido = (f"Hoy es {hoy:%Y-%m-%d}.\nTEXTOS:\n" + "\n\n".join(partes) + f"\n\nConversación:\n{antes}\nPregunta: {e['pregunta']}"
                  + (f"\n\nCORRIGE: {e['correccion']}" if e.get("correccion") else ""))
        # Dos modelos: uno rápido, que copia bien los textos, hace el borrador; el otro, que sigue mejor las reglas, lo corrige.
        if self.borrador:
            primero = self.modelo_json(instrucciones, pedido, self.borrador)
            pedido += "\n\n" + BORRADOR + json.dumps(primero, ensure_ascii=False)
        d = self.modelo_json(instrucciones, pedido)
        accion = d.get("accion")
        respuesta = (d.get("respuesta") or "").strip() or NO_ENCONTRE
        respuesta = respuesta.replace("\u2011", "-").replace("\u202f", " ")  # guiones y espacios raros esconden los códigos
        cita = [str(f) for f in d.get("fuentes", [])]
        molestia = d.get("molestia") or next((f[8:] for f in cita if f.startswith("ALIVIAN:")), "resequedad")
        alivian = [t for t in e["textos"] if t["id"] == f"ALIVIAN:{molestia}"]
        if alivian and accion in ("pregunta", "responde") and "molestia" in temas:
            respuesta = f"{ALARMA}\n\nSi no hay, según sus fichas pueden aliviar: {alivian[0]['texto']}\n\n{DESPUES}"
            d["fuentes"] = [alivian[0]["id"]]
        # Las listas de datos las escribe el programa, sin pasar por el modelo: así son exactas y completas.
        fuentes = [str(f) for f in d.get("fuentes", [])]
        listas = [t for t in e["textos"] if t["tipo"] in ("lotes", "vencimientos", "minimos", "opciones", "agenda", "citas") or (t["tipo"] == "stock" and t["id"] in fuentes)]
        fuentes += [t["id"] for t in listas if t["id"] not in fuentes]
        if any(t["id"].startswith("STOCK") for t in listas):  # los números de existencias, solo en la lista
            respuesta = " ".join(x for x in re.split(r"(?<=[.])\s+", respuesta) if not re.search(r"\d+ (unidad|disponible|vencid)", x)) or "Esto es lo que hay, por almacén."
        if any(t["tipo"] == "agenda" for t in listas):  # las horas, solo en la lista; nunca se inventa un turno
            respuesta = " ".join(x for x in re.split(r"(?<!Dr\.)(?<=[.?])\s+", respuesta) if not re.search(r"\b\d{1,2}(:\d\d| ?(h|am|pm)\b)", x))
            listas.append({"tipo": "aviso", "id": "", "texto": EN_SGH})
        if any(t["tipo"] == "opciones" for t in listas):  # los códigos, solo en la lista
            respuesta = " ".join(x for x in re.split(r"(?<=[.:])\s+", respuesta) if not re.search(r"\b(LUN|MONT)-\d", x))
        # Los servicios que coinciden van todos, aunque el modelo olvide uno o su código.
        coinciden = [t for t in e["textos"] if t["tipo"] == "coinciden" and "servicio" in temas]
        if coinciden:
            codigos = re.findall(r"\b\d{3}\b", coinciden[0]["texto"])
            cual = re.search(r"(?i)\b(cu[aá]l|qu[eé])\b.*\b(marco|marcar|servicio)\b", e["pregunta"])
            if cual or (len(codigos) <= 4 and any(c not in respuesta for c in codigos)):
                listas.append(coinciden[0])
                fuentes.append(coinciden[0]["id"])
            if cual:
                accion = "pregunta" if len(codigos) > 1 else "responde"
                listas += [{"texto": CUAL_ORDEN}] if len(codigos) > 1 else []
        # La norma citada va con sus palabras: el resumen puede dejar fuera una condición. Si manda preguntar algo, se pregunta.
        if "norma" in temas and not alivian:
            normas = [t for t in e["textos"] if t["tipo"] == "norma" and t["id"] in fuentes][:2]
            preguntas = [m for t in normas for m in re.findall(r"Pregunte (.*?)\.", t["texto"])]
            listas += normas + [{"texto": f"Pregunte {m}."} for m in preguntas]
            if preguntas:  # falta un dato: el modelo no puede calcular plazos
                accion = "pregunta" if accion == "responde" else accion
                respuesta = " ".join(x for x in re.split(r"(?<=[.?])\s+", respuesta) if not re.search(r"\d+ ?h(oras?)?\b", x))
        if "LUNAS QUE CUMPLEN" in fuentes and not e["entendido"].get("medida"):
            listas.append({"texto": QUE_MEDIDA})
            accion = "pregunta"
        # Con un seguro, el precio particular no va: lo que paga lo dice caja.
        if "NORMA:N05" in fuentes and "precio" in e["entendido"].get("temas", []):
            respuesta = " ".join(x for x in re.split(r"(?<=[.?])\s+", respuesta) if "S/" not in x) or NO_ENCONTRE
            fuentes = [f for f in fuentes if not f.startswith("PRECIO:")]
            accion = "no responde"
        respuesta = "\n\n".join([respuesta] + [t["texto"] for t in listas])
        # Un precio pedido se da siempre, aunque el modelo lo olvide.
        precios = [t for t in e["textos"] if t["tipo"] == "precio" and "S/" in t["texto"]]
        if len(precios) == 1 and "S/" not in respuesta and not any(t["id"] == "NORMA:N05" for t in e["textos"] if t["id"] in fuentes):
            respuesta += "\n\n" + precios[0]["texto"]
        if any(f.startswith("IGUALES") for f in fuentes) and "aprueba" not in respuesta and re.search(r"(?i)mismo|igual|otr[oa]|reempla|cambi", e["pregunta"]):
            respuesta += " " + CAMBIO_APRUEBA
        return {"accion": accion if accion in ("responde", "pregunta", "no responde", "deriva") else "responde", "respuesta": respuesta, "fuentes": fuentes,
                "correccion": "", "intentos": e["intentos"] + 1}

    def revisar_respuesta(self, e: Estado) -> Estado:
        regla = self.consultar("reglas", momento="respuesta", texto=e["respuesta"])
        contexto = " ".join(t["texto"] + " " + t["id"] for t in e["textos"]) + e["pregunta"]
        numeros = lambda t: {n.replace(",", "") for n in re.findall(r"S/\.? ?([\d,]+(?:\.\d+)?)", t)}
        buscados = {f"{float(n):.2f}" for n in numeros(contexto) if n}
        faltas = [f"el precio S/ {n} no está en TEXTOS" for n in numeros(e["respuesta"]) if n and f"{float(n):.2f}" not in buscados]
        faltas += [f"el código {c} no está en TEXTOS" for c in set(re.findall(r"\b(?:MED|LUN|LUNA|MONT|MON)-\d+\b", e["respuesta"])) if c not in contexto]
        ids = {t["id"] for t in e["textos"]}
        fuentes = [f for f in e["fuentes"] if f in ids]
        if regla:
            faltas.append(regla[0]["mensaje"])
        if faltas and e["intentos"] < 2:
            return {"correccion": "; ".join(faltas), "fuentes": fuentes}
        if regla:
            return {"accion": regla[0]["accion"], "respuesta": regla[0]["mensaje"], "fuentes": [], "correccion": ""}
        if faltas:
            return {"accion": "no responde", "respuesta": NO_PUEDO, "fuentes": [], "correccion": ""}
        # Una existencia siempre lleva la fecha de su corte, aunque el modelo la olvide.
        cortes = {m for t in e["textos"] if t["id"] in fuentes for m in re.findall(r"corte del (\d{4}-\d\d-\d\d)", t["texto"])}
        if cortes and not any(c in e["respuesta"] for c in cortes):
            return {"respuesta": f"{e['respuesta']} (Corte del {max(cortes)}.)", "fuentes": fuentes, "correccion": ""}
        return {"fuentes": fuentes, "correccion": ""}
