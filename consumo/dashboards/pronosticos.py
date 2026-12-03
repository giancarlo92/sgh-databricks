"""Genera pronosticos.lvdash.json, el AI/BI Dashboard SGH · Pronósticos.

Solo gráficos, pensados para leerse sin conocimientos técnicos: lo que pasó y lo que se espera en los próximos
3 meses. La comparación de modelos y la prueba frente a lo real son parte del estudio y están en
lakehouse/predicciones/README.md, no en el dashboard. Lee la última ejecución del job SGH - Pronósticos.

Pestañas: Citas y atenciones, Recaudación y Farmacia. Arriba, la fecha *Datos hasta* y la confianza de cada
serie (🟢 alta, 🟡 media o 🔴 baja, según cuánto acertó el modelo en el torneo). Cada serie tiene dos gráficos:
- Mes a mes: barras de los meses reales y de los esperados. El mes en curso apila lo real y lo que falta.
- Entre cuánto y cuánto: por cada mes esperado, barras del mínimo, lo esperado y el máximo probable.
Con confianza baja no se muestra el pronóstico: solo los meses reales completos.

Filtro global: Sede. Las ventas de farmacia no tienen sede y se muestran siempre en total.

Ejecuta `python -B dashboards/pronosticos.py` desde consumo después de editar este archivo.
"""

from pathlib import Path

from comun import ENTERO, FECHA, MONEDA, TODAS
from lakeview import cargar_datasets, contador, escribir, filtro, pagina, serie_tiempo, texto, ubicar

DATASETS = cargar_datasets("pronosticos")

PARAMETROS = {"sede": ("STRING", TODAS)}


def encabezado(nombre, tema, detalle, series):
    """Dos filas: qué muestra la pestaña y cómo leerla; luego hasta qué día hay datos y la confianza de cada serie.

    `series` = [(clave, título)]. Cada confianza lee ds_<clave>_confianza.
    """
    ancho = 6 // (len(series) + 1)
    w = [
        ubicar(texto(f"txt_{nombre}", [
            f"## {tema}\n",
            f"{detalle} A la izquierda, en gris lo que ya pasó y en azul lo que esperamos. A la derecha, "
            "cada mes con su **mínimo**, lo **esperado** y su **máximo** probable. La **confianza** dice cuánto "
            "acertó el pronóstico al probarlo con meses pasados: 🟢 alta, 🟡 media o 🔴 baja. Con confianza baja "
            "solo se muestra lo real.\n"]), 0, 0, 6, 2),
        ubicar(contador(f"k_corte_{nombre}", "ds_corte", "fecha_corte", "Datos hasta", FECHA), 0, 2, ancho, 2),
    ]
    for i, (clave, titulo) in enumerate(series, start=1):
        w.append(ubicar(contador(f"k_confianza_{clave}", f"ds_{clave}_confianza", "confianza",
                                 f"Confianza · {titulo}"), ancho * i, 2, ancho, 2))
    return w


def rango(nombre, ds, titulo, descripcion, eje, formato):
    """Barras agrupadas por mes: mínimo, esperado y máximo, uno al lado del otro y con su valor."""
    w = serie_tiempo(nombre, ds, "mes", "valor", titulo, descripcion, eje, serie="nivel", leyenda=" ", tipo="bar",
                     formato=formato, etiquetas=True)
    w["spec"]["mark"] = {"layout": "group"}
    return colores(w, {"  Mínimo": "#9ECAE9", " Esperado": "#2E86C1", "Máximo": "#1B4F72"})


def colores(widget, mapa):
    """Colores fijos por valor de la leyenda."""
    widget["spec"]["encodings"]["color"]["scale"]["mappings"] = [{"value": v, "color": c} for v, c in mapa.items()]
    return widget


def bloque(clave, titulo, y, moneda=False):
    """Mes a mes y rango de una serie, desde la fila `y`. Devuelve (widgets, siguiente y)."""
    formato = MONEDA if moneda else ENTERO
    w = [
        ubicar(colores(serie_tiempo(f"g_{clave}_meses", f"ds_{clave}_meses", "mes", "valor", f"{titulo}: mes a mes",
                                    "El mes en curso suma lo real y lo que falta", titulo, serie="tipo", leyenda=" ",
                                    tipo="bar", formato=formato, etiquetas=True),
                       {"Real": "#A6ACAF", "Esperado": "#2E86C1"}), 0, y, 3, 7),
        ubicar(rango(f"g_{clave}_rango", f"ds_{clave}_rango", f"{titulo}: entre cuánto y cuánto",
                     "Lo mínimo, lo esperado y lo máximo probable de cada mes", titulo, formato), 3, y, 3, 7),
    ]
    return w, y + 7


def paginas():
    citas = encabezado("citas", "Citas y atenciones", "Lo que se espera en los próximos 3 meses.",
                       [("atenciones", "Atenciones"), ("citas", "Citas")])
    w, y = bloque("atenciones", "Atenciones", 4)
    citas += w
    citas += bloque("citas", "Citas", y)[0]
    recaudacion = encabezado("recaudacion", "Recaudación", "Cobros de caja esperados en los próximos 3 meses.",
                             [("recaudacion", "Recaudación")])
    recaudacion += bloque("recaudacion", "Recaudación (S/)", 4, moneda=True)[0]
    farmacia = encabezado("farmacia", "Farmacia", "Ventas esperadas en los próximos 3 meses, de todas las "
                          "sedes.", [("unidades", "Unidades"), ("importe", "Importe")])
    w, y = bloque("unidades", "Unidades vendidas", 4)
    farmacia += w
    farmacia += bloque("importe", "Importe vendido (S/)", y, moneda=True)[0]
    filtros = {"name": "filtros", "displayName": "Filtros", "pageType": "PAGE_TYPE_GLOBAL_FILTERS", "layout": [
        ubicar(filtro("f_sede", "sede", "Sede", DATASETS, opciones=("ds_opt_sedes", "sede")), 0, 0, 1, 1)]}
    return [pagina("citas", "Citas y atenciones", citas), pagina("recaudacion", "Recaudación", recaudacion),
            pagina("farmacia", "Farmacia", farmacia), filtros]


if __name__ == "__main__":
    escribir(Path(__file__).with_name("pronosticos.lvdash.json"), DATASETS, PARAMETROS, paginas())
