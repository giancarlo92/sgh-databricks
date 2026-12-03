"""Piezas para armar dashboards de AI/BI (Lakeview) desde Python.

El SQL no vive aquí: las consultas de cada dashboard están en consumo/sql/<tablero>.sql, y cada una empieza
con `-- @dataset <nombre>: <título>`. Sus parámetros (:fechas, :sede, ...) se detectan en el propio SQL. Python
solo arma las pestañas con widgets ubicados en una cuadrícula de 6 columnas. Los parámetros del tablero se declaran
como {nombre: (tipo, valor inicial)}; el tipo "RANGO_FECHAS" es el rango de Fechas.

Los widgets solo nombran columnas de su dataset, sin agregar: cada valor que muestran (conteo, suma, tasa, semana o
mes) ya viene calculado en el SQL, con una fila por barra, punto o porción y una sola fila para los contadores.
"""

import json
import re
from pathlib import Path

SQL = Path(__file__).resolve().parents[1] / "sql"
DATASET = re.compile(r"^-- @dataset (\w+): ([^\n]+)\n", re.MULTILINE)
# :parametro o :parametro.min. No toma horas ('09:00'), formatos ('HH:mm') ni casts (::).
PARAMETRO = re.compile(r"(?<![\w:]):([a-z_][a-z0-9_]*)")
COMENTARIO = re.compile(r"--[^\n]*")


def cargar_datasets(tablero):
    """Lee las consultas de sql/<tablero>.sql: {nombre: {"titulo", "params", "sql"}}."""
    texto = (SQL / f"{tablero}.sql").read_text(encoding="utf-8")
    marcas = list(DATASET.finditer(texto))
    if not marcas:
        raise ValueError(f"sql/{tablero}.sql no tiene consultas '-- @dataset <nombre>: <título>'")
    datasets = {}
    for marca, siguiente in zip(marcas, marcas[1:] + [None]):
        sql = texto[marca.end():siguiente.start() if siguiente else None].strip()
        params = list(dict.fromkeys(PARAMETRO.findall(COMENTARIO.sub("", sql))))
        datasets[marca[1]] = {"titulo": marca[2], "params": params, "sql": sql}
    return datasets


def campo(nombre):
    """Columna del dataset, tal cual."""
    return {"name": nombre, "expression": f"`{nombre}`"}


def consulta(ds, columnas):
    """Consulta del widget: las columnas del dataset, fila por fila."""
    return [{"name": "main_query", "query": {"datasetName": ds, "fields": [campo(c) for c in columnas],
                                             "disaggregated": True}}]


def marco(titulo, descripcion=None):
    m = {"showTitle": True, "title": titulo}
    if descripcion:
        m["showDescription"] = True
        m["description"] = descripcion
    return m


def ubicar(widget, x, y, w, h):
    return {"widget": widget, "position": {"x": x, "y": y, "width": w, "height": h}}


def texto(nombre, lineas):
    return {"name": nombre, "multilineTextboxSpec": {"lines": lineas}}


def nota(nombre, titulo, detalle):
    """Encabezado de la pestaña, en la primera fila."""
    return ubicar(texto(nombre, [f"**{titulo}** · {detalle}\n"]), 0, 0, 6, 1)


def dataset(nombre, definicion, parametros):
    params = []
    for p in definicion["params"]:
        tipo, valor = parametros[p]
        if tipo == "RANGO_FECHAS":
            params.append({"displayName": p, "keyword": p, "dataType": "DATE", "complexType": "RANGE",
                           "defaultSelection": {"range": {"dataType": "DATE", "min": {"value": valor[0]},
                                                          "max": {"value": valor[1]}}}})
        else:
            params.append({"displayName": p, "keyword": p, "dataType": tipo,
                           "defaultSelection": {"values": {"dataType": tipo, "values": [{"value": valor}]}}})
    salida = {"name": nombre, "displayName": definicion["titulo"],
              "queryLines": definicion["sql"].strip().splitlines(keepends=True)}
    if params:
        salida["parameters"] = params
    return salida


def filtro(nombre, parametro, titulo, datasets, tipo="filter-single-select", opciones=None):
    """Filtro ligado al parámetro en todos los datasets que lo usan. `opciones` = (dataset, columna)."""
    queries, campos = [], []
    if opciones:
        ds, columna = opciones
        queries.append({"name": "opciones", "query": {"datasetName": ds, "fields": [campo(columna)],
                                                      "disaggregated": False}})
        campos.append({"fieldName": columna, "displayName": titulo, "queryName": "opciones"})
    for ds, d in datasets.items():
        if parametro in d["params"]:
            q = f"param_{ds}_{parametro}"
            queries.append({"name": q, "query": {"datasetName": ds,
                                                 "parameters": [{"name": parametro, "keyword": parametro}],
                                                 "disaggregated": False}})
            campos.append({"parameterName": parametro, "queryName": q})
    return {"name": nombre, "queries": queries, "spec": {
        "version": 2, "widgetType": tipo, "encodings": {"fields": campos}, "frame": marco(titulo)}}


def contador(nombre, ds, columna, titulo, formato=None, descripcion=None):
    """Un valor: la columna de un dataset de una sola fila."""
    valor = {"fieldName": columna, "displayName": titulo}
    if formato:
        valor["format"] = formato
    return {"name": nombre, "queries": consulta(ds, [columna]),
            "spec": {"version": 2, "widgetType": "counter", "encodings": {"value": valor},
                     "frame": marco(titulo, descripcion)}}


def tabla(nombre, ds, columnas, titulo, descripcion=None):
    return {"name": nombre, "queries": consulta(ds, [c for c, _ in columnas]),
            "spec": {"version": 2, "widgetType": "table",
                     "encodings": {"columns": [{"fieldName": c, "displayName": t} for c, t in columnas]},
                     "frame": marco(titulo, descripcion)}}


def _color(columnas, encodings, serie, leyenda):
    if serie:
        columnas.insert(1, serie)
        encodings["color"] = {"fieldName": serie, "scale": {"type": "categorical"}, "displayName": leyenda}


def barras_horizontales(nombre, ds, categoria, valor, titulo, descripcion=None, eje="", serie=None,
                        leyenda="", formato=None, orden="x-reversed"):
    """Barras horizontales; por defecto un ranking de mayor a menor, `natural-order` ordena por el texto."""
    columnas = [categoria, valor]
    x = {"fieldName": valor, "scale": {"type": "quantitative"}, "displayName": eje}
    if formato:
        x["format"] = formato
    encodings = {"x": x, "y": {"fieldName": categoria, "scale": {"type": "categorical", "sort": {"by": orden}},
                               "displayName": " "}}
    _color(columnas, encodings, serie, leyenda)
    return {"name": nombre, "queries": consulta(ds, columnas),
            "spec": {"version": 3, "widgetType": "bar", "encodings": encodings, "frame": marco(titulo, descripcion)}}


def barras_categorias(nombre, ds, categoria, valor, titulo, descripcion=None, eje="", serie=None,
                      leyenda="", formato=None, orden=None):
    """Barras verticales por categoría; `orden='natural-order'` las ordena por el texto."""
    columnas = [categoria, valor]
    y = {"fieldName": valor, "scale": {"type": "quantitative"}, "displayName": eje}
    if formato:
        y["format"] = formato
    escala = {"type": "categorical"}
    if orden:
        escala["sort"] = {"by": orden}
    encodings = {"x": {"fieldName": categoria, "scale": escala, "displayName": " "}, "y": y}
    _color(columnas, encodings, serie, leyenda)
    return {"name": nombre, "queries": consulta(ds, columnas),
            "spec": {"version": 3, "widgetType": "bar", "encodings": encodings, "frame": marco(titulo, descripcion)}}


def serie_tiempo(nombre, ds, fecha, valor, titulo, descripcion=None, eje="", serie=None, leyenda="",
                 tipo="line", formato=None, eje_x=" ", etiquetas=False):
    """Serie en el tiempo, línea o barras. La semana o el mes de `fecha` vienen ya truncados en el SQL."""
    columnas = [fecha, valor]
    y = {"fieldName": valor, "scale": {"type": "quantitative"}, "displayName": eje}
    if formato:
        y["format"] = formato
    encodings = {"x": {"fieldName": fecha, "scale": {"type": "temporal"}, "displayName": eje_x}, "y": y}
    _color(columnas, encodings, serie, leyenda)
    if etiquetas:
        encodings["label"] = {"show": True}
    return {"name": nombre, "queries": consulta(ds, columnas),
            "spec": {"version": 3, "widgetType": tipo, "encodings": encodings, "frame": marco(titulo, descripcion)}}


serie_semanal = serie_tiempo


def puntos(nombre, ds, categoria, valor, titulo, descripcion, eje, serie=None, leyenda=None,
           orden="x-reversed", dominio=None):
    """Ranking de puntos: valor en x y categoría en y."""
    columnas = [categoria, valor]
    x = {"fieldName": valor, "scale": {"type": "quantitative"}, "displayName": eje}
    if dominio:
        x["scale"]["domain"] = {"min": dominio[0], "max": dominio[1]}
    escala_y = {"type": "categorical"}
    if orden:
        escala_y["sort"] = {"by": orden}
    encodings = {"x": x, "y": {"fieldName": categoria, "scale": escala_y, "displayName": " "}}
    _color(columnas, encodings, serie, leyenda)
    encodings["label"] = {"show": True}
    return {"name": nombre, "queries": consulta(ds, columnas),
            "spec": {"version": 3, "widgetType": "scatter", "encodings": encodings,
                     "mark": {"size": 4}, "frame": marco(titulo, descripcion)}}


def dona(nombre, ds, categoria, valor, titulo, descripcion, leyenda, formato=None):
    angulo = {"fieldName": valor, "scale": {"type": "quantitative"}, "displayName": " "}
    if formato:
        angulo["format"] = formato
    return {"name": nombre, "queries": consulta(ds, [categoria, valor]),
            "spec": {"version": 3, "widgetType": "pie", "encodings": {
                "angle": angulo,
                "color": {"fieldName": categoria, "scale": {"type": "categorical"}, "displayName": leyenda},
                "label": {"show": True}},
                "frame": marco(titulo, descripcion)}}


def pagina(nombre, titulo, layout):
    return {"name": nombre, "displayName": titulo, "pageType": "PAGE_TYPE_CANVAS", "layout": layout}


def filtros_globales(datasets):
    """Panel de filtros globales: Fechas y Sede, aplicados a todas las pestañas."""
    return {"name": "filtros", "displayName": "Filtros", "pageType": "PAGE_TYPE_GLOBAL_FILTERS", "layout": [
        ubicar(filtro("f_fechas", "fechas", "Fechas", datasets, tipo="filter-date-range-picker"), 0, 0, 1, 1),
        ubicar(filtro("f_sede", "sede", "Sede", datasets, opciones=("ds_opt_sedes", "sede")), 0, 1, 1, 1),
    ]}


def escribir(destino, datasets, parametros, paginas):
    """Escribe el dashboard. Si `paginas` no trae el panel de filtros globales, lo agrega."""
    if not any(p.get("pageType") == "PAGE_TYPE_GLOBAL_FILTERS" for p in paginas):
        paginas = paginas + [filtros_globales(datasets)]
    desconocidos = {p for d in datasets.values() for p in d["params"]} - set(parametros)
    if desconocidos:
        raise ValueError(f"Parámetros sin declarar en el tablero: {sorted(desconocidos)}")
    tablero = {"datasets": [dataset(n, d, parametros) for n, d in datasets.items()], "pages": paginas}
    Path(destino).write_text(json.dumps(tablero, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    pestanas = sum(p.get("pageType") == "PAGE_TYPE_CANVAS" for p in paginas)
    print(f"Escrito {Path(destino).name}: {len(tablero['datasets'])} datasets, {pestanas} pestañas")
