# Databricks notebook source
# MAGIC %md
# MAGIC # SGH · Verificación de consultas de Gold
# MAGIC
# MAGIC Ejecuta cada consulta de `inicio/` y `reportes/` con valores de muestra de Gold y comprueba que devuelve filas
# MAGIC evaluables. Las consultas y la muestra están en archivos `.sql`. Este notebook solo las ejecuta con parámetros:
# MAGIC SQL no puede leer otros archivos. Falla si alguna consulta falla.

# COMMAND ----------

import re
from datetime import date
from pathlib import Path

from pyspark.sql import functions as F

dbutils.widgets.text("gold_dir", "")
GOLD_DIR = Path(dbutils.widgets.get("gold_dir"))
CARPETAS = {"inicio": 9, "reportes": 10}

# Tipo de cada parámetro que usan las consultas.
TIPOS = {
    "desde": date, "hasta": date, "sede_id": int, "especialidad_id": int, "almacen_id": int, "producto_id": int,
    "cajero_id": str, "afiliacion_id": str, "busqueda": str, "nivel_riesgo": str,
}
# Columna de muestra.sql que alimenta cada parámetro. desde y hasta usan el periodo completo salvo excepción.
MUESTRAS_GENERALES = {"desde": "desde", "hasta": "hasta"}
MUESTRAS = {
    "inicio/proximos_vencimientos": {"desde": "inicio_vencimiento", "hasta": "fin_vencimiento"},
    "reportes/arqueo_caja_diario": {"sede_id": "sede_caja", "desde": "fecha_caja", "hasta": "fecha_caja"},
    "reportes/balance_general_por_sede": {"sede_id": "sede_caja", "desde": "fecha_caja", "hasta": "fecha_caja"},
    "reportes/historial_medicamentos": {"afiliacion_id": "afiliacion_historial"},
    "reportes/kardex": {"almacen_id": "almacen_kardex", "producto_id": "producto_kardex",
                        "desde": "fecha_kardex", "hasta": "fecha_kardex"},
    "reportes/medicamentos_proximos_a_vencer": {"almacen_id": "almacen_vencimientos"},
    "reportes/stock_medicamentos": {"almacen_id": "almacen_stock"},
    "reportes/ventas_del_dia": {"almacen_id": "almacen_venta"},
}
MARCADOR = re.compile(r"(?<![\w:]):([a-z_][a-z0-9_]*)\b")
COMENTARIO = re.compile(r"(?m)^[ \t]*--[^\n]*")

# COMMAND ----------


def leer(ruta):
    return ruta.read_text(encoding="utf-8").strip().removesuffix(";")


def parametros(nombre, sql, muestra):
    """Valores para los marcadores :parametro de la consulta. Sin muestra, el parámetro va vacío (NULL)."""
    claves = MUESTRAS_GENERALES | MUESTRAS.get(nombre, {})
    valores = {}
    for marcador in sorted(set(MARCADOR.findall(COMENTARIO.sub("", sql)))):
        tipo = TIPOS[marcador]  # KeyError: parámetro nuevo sin tipo declarado
        valor = muestra.get(claves[marcador]) if marcador in claves else None
        if marcador in claves and valor is None:
            raise ValueError(f"falta una muestra de Gold para {marcador}")
        valores[marcador] = None if valor is None else tipo(valor) if tipo is not date else valor
    return valores


def evaluar(sql, valores):
    """Filas devueltas y filas con todas sus columnas evaluables (fuerza a calcular cada columna)."""
    df = spark.sql(sql, args=valores)
    largo = F.length(F.to_json(F.struct(*[df[c] for c in df.columns])))
    fila = df.select(largo.alias("largo")).agg(F.count("*").alias("filas"),
                                               F.count_if(F.col("largo") > 0).alias("evaluadas")).first()
    return fila["filas"], fila["evaluadas"]

# COMMAND ----------

muestra = spark.sql(leer(GOLD_DIR / "muestra.sql")).first().asDict()
consultas = {}
for carpeta, esperadas in CARPETAS.items():
    rutas = sorted((GOLD_DIR / carpeta).glob("*.sql"))
    if len(rutas) != esperadas:
        raise ValueError(f"{carpeta} esperaba {esperadas} consultas y contiene {len(rutas)}")
    consultas |= {f"{carpeta}/{ruta.stem}": leer(ruta) for ruta in rutas}

fallidas = []
for nombre, sql in consultas.items():
    try:
        filas, evaluadas = evaluar(sql, parametros(nombre, sql, muestra))
        if filas != evaluadas:
            raise ValueError("hay filas con columnas que no se pudieron evaluar")
        print(f"OK {nombre} · {filas} filas")
    except Exception as exc:
        fallidas.append(nombre)
        print(f"ERROR {nombre} · {type(exc).__name__}: {str(exc)[:200]}")

print(f"{len(consultas)} consultas · {len(fallidas)} fallidas")
if fallidas:
    raise RuntimeError("Consultas de Gold con error: " + ", ".join(fallidas))
