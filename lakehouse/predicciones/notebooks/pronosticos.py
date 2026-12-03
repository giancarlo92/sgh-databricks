# Databricks notebook source
# MAGIC %md
# MAGIC # SGH · Pronósticos
# MAGIC
# MAGIC Pronostica los próximos 3 meses de cinco series diarias de Gold: atenciones, citas, recaudación,
# MAGIC unidades vendidas e importe vendido en farmacia. Las tres primeras van por sede y en total.
# MAGIC
# MAGIC 1. Arma cada serie día a día hasta la fecha de corte: el último día con actividad registrada.
# MAGIC 2. **Torneo de modelos con meses reales.** Cada modelo pronostica 12 semanas desde fechas pasadas del periodo
# MAGIC    real, entrenando solo con días reales, y se compara con lo que pasó. Se mide el error del total de cada
# MAGIC    bloque de 4 semanas (1er, 2do y 3er mes). Gana el modelo con menor error medio.
# MAGIC 3. **Dos pruebas de estudio** que no deciden: la misma prueba entrenando con la historia generada (que copia
# MAGIC    días reales y por eso ve el examen) y una prueba dentro de los meses generados.
# MAGIC 4. Pronostica con el ganador hasta el fin del tercer mes después del corte, entrenando con lo mismo que se
# MAGIC    probó. El rango sale del mayor error del ganador en cada mes del torneo.
# MAGIC 5. Guarda también la **prueba visible**: lo que cada modelo habría pronosticado desde el cierre de hace dos
# MAGIC    meses, para compararlo con lo que pasó.
# MAGIC 6. Anexa el resultado a `gold.predicciones.pronosticos` y `gold.predicciones.evaluacion` (las crea
# MAGIC    `sql/tablas.sql`), y registra las métricas en MLflow.
# MAGIC
# MAGIC Con el widget `solo` (por ejemplo `Atenciones|Todas`) corre solo esa serie y no publica nada: es la prueba
# MAGIC pequeña antes de la ejecución completa.

# COMMAND ----------

# MAGIC %pip install torch --index-url https://download.pytorch.org/whl/cpu --quiet

# COMMAND ----------

# MAGIC %pip install "chronos-forecasting>=2.0" prophet statsforecast holidays "typing_extensions>=4.13" --quiet

# COMMAND ----------

dbutils.library.restartPython()

# COMMAND ----------

import logging
import warnings
from datetime import datetime, timezone
from pathlib import Path

import numpy as np
import pandas as pd

warnings.filterwarnings("ignore")
logging.getLogger("cmdstanpy").setLevel(logging.WARNING)
logging.getLogger("prophet").setLevel(logging.ERROR)

# Las consultas viven en lakehouse/predicciones/sql. Las tablas las crea tablas.sql en la tarea anterior del job.
dbutils.widgets.text("sql_dir", "")
dbutils.widgets.text("meses", "3")
dbutils.widgets.text("experimento", "")
dbutils.widgets.text("real_desde", "2026-08-01")
dbutils.widgets.text("generada_hasta", "2026-07-19")
dbutils.widgets.text("solo", "")
SQL_DIR = Path(dbutils.widgets.get("sql_dir"))
MESES = int(dbutils.widgets.get("meses"))
# Primer día de actividad real normal y último día de historia generada, si la hay.
# Vacíos = no hay historia generada: toda la serie cuenta.
REAL_DESDE = pd.Timestamp(dbutils.widgets.get("real_desde") or "NaT")
GENERADA_HASTA = pd.Timestamp(dbutils.widgets.get("generada_hasta") or "NaT")
SOLO = dbutils.widgets.get("solo").strip()
TABLA_PRONOSTICOS = "gold.predicciones.pronosticos"
TABLA_EVALUACION = "gold.predicciones.evaluacion"

BLOQUES = (("mes1", 0, 28), ("mes2", 28, 56), ("mes3", 56, 84))  # 3 bloques de 4 semanas
PRUEBA_DIAS = 84
MIN_ENTRENAMIENTO = 28  # días mínimos de historia antes de cada fecha pasada
MIN_DIAS_BLOQUE = 21    # un bloque cuenta si tiene al menos 3 semanas reales
PASO_ANIO = 21          # en la prueba dentro de los meses generados, una fecha cada 3 semanas
GENERADO_EN = datetime.now(timezone.utc).replace(microsecond=0)

# Pruebas del torneo. Solo la primera decide el ganador y la confianza.
REAL, CON_HISTORIA, ANIO = "Meses reales", "Con historia generada", "Año generado"

# COMMAND ----------

# MAGIC %md
# MAGIC ## Series diarias

# COMMAND ----------

def consulta(archivo):
    """Ejecuta un archivo de lakehouse/predicciones/sql y devuelve el DataFrame de Spark."""
    return spark.sql((SQL_DIR / archivo).read_text(encoding="utf-8"))


CORTE = consulta("corte.sql").first()["fecha_corte"]
CORTE_TS = pd.Timestamp(CORTE)
# Pronóstico hasta el fin del tercer mes después del mes del corte.
FIN = (CORTE_TS + pd.offsets.MonthEnd(0)) + pd.offsets.MonthEnd(MESES)
HORIZONTE = (FIN - CORTE_TS).days
# Prueba visible: desde el cierre del mes de hace dos meses hasta el corte.
ORIGEN_PRUEBA = (CORTE_TS + pd.offsets.MonthEnd(0)) - pd.offsets.MonthEnd(2)
print("Fecha de corte:", CORTE, "· pronóstico hasta", FIN.date(), f"({HORIZONTE} días)",
      "· prueba visible desde", ORIGEN_PRUEBA.date())


def inicio_serie(df):
    """Primer mes con actividad normal: empieza en su primera semana y suma al menos un cuarto de un mes típico.

    Deja fuera los meses casi vacíos del principio (un arranque a mitad de mes o pagos adelantados de unas pocas
    citas) sin perder un mes que empieza después de un feriado, como enero.
    """
    activo = df[df["valor"] > 0]
    meses = activo["fecha"].dt.to_period("M")
    total = activo.groupby(meses)["valor"].sum()
    primer_dia = activo.groupby(meses)["fecha"].min()
    for mes in total.index:
        if total[mes] >= 0.25 * total.median() and primer_dia[mes].day <= 7:
            return mes.to_timestamp()
    return activo["fecha"].min()


def series_diarias(df):
    """Devuelve {sede: serie diaria} con 'Todas' y cada sede, rellenando con 0 los días sin actividad."""
    df = df[df["fecha"] <= CORTE_TS]
    dias = pd.date_range(inicio_serie(df), CORTE_TS, freq="D")
    salida = {"Todas": df.groupby("fecha")["valor"].sum().reindex(dias, fill_value=0.0)}
    for sede, grupo in df.dropna(subset=["sede"]).groupby("sede"):
        if grupo["valor"].sum() > 0:
            salida[sede] = grupo.groupby("fecha")["valor"].sum().reindex(dias, fill_value=0.0)
    return salida


datos = consulta("series.sql").toPandas()
datos["fecha"] = pd.to_datetime(datos["fecha"])
if REAL_DESDE is pd.NaT:
    REAL_DESDE = datos["fecha"].min()
SERIES = {nombre: series_diarias(grupo) for nombre, grupo in datos.groupby("serie", sort=False)}
if SOLO:
    serie_solo, _, sede_solo = SOLO.partition("|")
    SERIES = {n: {s: y for s, y in por_sede.items() if s == (sede_solo or "Todas")}
              for n, por_sede in SERIES.items() if n == serie_solo}
    print("Prueba pequeña: solo", SOLO, "· no se publica nada")
for nombre, por_sede in SERIES.items():
    print(nombre, {sede: f"{len(s)} días, media {s.mean():.1f}" for sede, s in por_sede.items()})

# COMMAND ----------

# MAGIC %md
# MAGIC ## Modelos del torneo
# MAGIC
# MAGIC | Modelo | Qué hace |
# MAGIC | --- | --- |
# MAGIC | Semana anterior | Repite la última semana. Referencia mínima. |
# MAGIC | Promedio 4 semanas | Promedio de las últimas 4 semanas por día de la semana. Referencia. |
# MAGIC | Promedio 4 semanas con feriados | Igual, pero baja los feriados según cuánto bajaron los feriados pasados. |
# MAGIC | Promedio diario 28 días | El mismo valor cada día: sirve para sedes que atienden días sueltos. |
# MAGIC | ETS | Suavizamiento exponencial con patrón semanal; elige solo si usa tendencia. |
# MAGIC | ARIMA | Modelo estadístico clásico con patrón semanal; elige solo su configuración. |
# MAGIC | Prophet con feriados | Tendencia, patrón semanal y feriados de Perú. |
# MAGIC | Chronos-2 | Modelo de IA preentrenado por Amazon con miles de series; no se entrena con estos datos. Recibe los feriados. |
# MAGIC | Combinado | Promedio de Promedio 4 semanas con feriados, ETS y Chronos-2. |
# MAGIC | Prophet con temporada anual | Prophet que además aprende un patrón anual. Solo en la prueba con historia generada: con 4 meses reales no hay año que aprender. |

# COMMAND ----------

import holidays
import torch
from chronos import BaseChronosPipeline
from prophet import Prophet
from statsforecast.models import AutoARIMA, AutoETS

from importlib.metadata import version

torch.set_num_threads(4)
logging.getLogger("cmdstanpy").disabled = True
logging.getLogger("prophet").setLevel(logging.ERROR)  # Prophet lo reajusta al importarse
print({p: version(p) for p in ("torch", "chronos-forecasting", "prophet", "statsforecast", "holidays")})
FERIADOS = holidays.Peru(years=range(CORTE_TS.year - 1, FIN.year + 1))
FERIADOS_DF = pd.DataFrame({"holiday": "feriado", "ds": pd.to_datetime(list(FERIADOS.keys()))})
CHRONOS = BaseChronosPipeline.from_pretrained("amazon/chronos-2", device_map="cpu")


def es_feriado(fechas):
    return np.array([1.0 if f.date() in FERIADOS else 0.0 for f in fechas])


def dias_futuros(y, h):
    return pd.date_range(y.index[-1] + pd.Timedelta(days=1), periods=h, freq="D")


def semana_anterior(y, h):
    return np.resize(y.iloc[-7:].to_numpy(), h)


def promedio_semanas(y, h, semanas=4):
    return np.resize(y.iloc[-7 * semanas:].to_numpy().reshape(semanas, 7).mean(axis=0), h)


def promedio_diario(y, h):
    return np.full(h, y.iloc[-28:].mean())


def factor_feriado(y):
    """Cuánto rinde un feriado frente al mismo día de la semana en las 4 semanas previas (entre 0 y 1)."""
    ratios = []
    for i, fecha in enumerate(y.index):
        if fecha.date() in FERIADOS and i >= 28:
            normal = y.iloc[i - 28:i:7].mean()
            if normal > 0:
                ratios.append(y.iloc[i] / normal)
    return float(np.clip(np.mean(ratios), 0, 1)) if ratios else 1.0


def con_feriados(base, y, h):
    return np.where(es_feriado(dias_futuros(y, h)) > 0, base * factor_feriado(y), base)


def promedio_4_semanas_feriados(y, h):
    return con_feriados(promedio_semanas(y, h, 4), y, h)


def ets(y, h):
    return AutoETS(season_length=7).forecast(y=y.to_numpy(), h=h)["mean"]


def arima(y, h):
    return AutoARIMA(season_length=7).forecast(y=y.to_numpy(), h=h)["mean"]


def prophet(y, h, anual=False):
    m = Prophet(holidays=FERIADOS_DF, weekly_seasonality=True, yearly_seasonality=anual, daily_seasonality=False,
                changepoint_prior_scale=0.05)
    m.fit(pd.DataFrame({"ds": y.index, "y": y.to_numpy()}))
    return m.predict(pd.DataFrame({"ds": dias_futuros(y, h)}))["yhat"].to_numpy()


def prophet_anual(y, h):
    if len(y) < 180:
        raise ValueError("menos de 6 meses de historia")
    return prophet(y, h, anual=True)


def chronos(y, h):
    futuro = dias_futuros(y, h)
    historia = pd.DataFrame({"id": "s", "timestamp": y.index, "target": y.to_numpy(), "feriado": es_feriado(y.index)})
    covariables = pd.DataFrame({"id": "s", "timestamp": futuro, "feriado": es_feriado(futuro)})
    salida = CHRONOS.predict_df(historia, future_df=covariables, prediction_length=h, quantile_levels=[0.5],
                                id_column="id", timestamp_column="timestamp", target="target")
    return salida["0.5"].to_numpy()


MODELOS = {"Semana anterior": semana_anterior, "Promedio 4 semanas": promedio_semanas,
           "Promedio 4 semanas con feriados": promedio_4_semanas_feriados, "Promedio diario 28 días": promedio_diario,
           "ETS": ets, "ARIMA": arima, "Prophet con feriados": prophet, "Chronos-2": chronos}
COMBINADO = ("Promedio 4 semanas con feriados", "ETS", "Chronos-2")
ANUAL = {"Prophet con temporada anual": prophet_anual}


def pronosticar_todos(y, h, anual=False):
    """Pronóstico de cada modelo y del combinado. Un modelo que no puede ajustarse se omite."""
    salida = {}
    for nombre, f in {**MODELOS, **(ANUAL if anual else {})}.items():
        try:
            salida[nombre] = np.clip(np.asarray(f(y, h), dtype=float)[:h], 0, None)
        except Exception as exc:
            print("  No se ajustó", nombre, type(exc).__name__, str(exc)[:120])
    partes = [salida[m] for m in COMBINADO if m in salida]
    if len(partes) == len(COMBINADO):
        salida["Combinado"] = np.mean(partes, axis=0)
    return salida


def confiabilidad(error):
    if error is None or np.isnan(error):
        return "Sin validar"
    return "Alta" if error <= 0.15 else "Media" if error <= 0.30 else "Baja"

# COMMAND ----------

# MAGIC %md
# MAGIC ## Torneo
# MAGIC
# MAGIC | Prueba | Fechas de partida | Entrena con | Mide | Decide |
# MAGIC | --- | --- | --- | --- | --- |
# MAGIC | Meses reales | Cada semana, desde que hay 4 semanas reales hasta 4 semanas antes del corte | Solo días reales | Los últimos meses | Sí |
# MAGIC | Con historia generada | Las mismas | Toda la serie, desde el inicio | Los últimos meses | No: los meses generados copian esos días |
# MAGIC | Año generado | Cada 3 semanas, en los meses generados | Toda la serie hasta esa fecha | Solo meses generados | No: mide las temporadas del generador |
# MAGIC
# MAGIC El error de cada mes es la suma de las diferencias absolutas entre el total pronosticado y el real, dividida
# MAGIC por la suma de lo real en todas las fechas de partida. Así una fecha con un mes casi vacío no infla el error.

# COMMAND ----------

def origenes_reales():
    """Una fecha por semana, terminando 4 semanas antes del corte, con al menos 4 semanas reales antes."""
    origenes, o = [], CORTE_TS - pd.Timedelta(days=28)
    while (o - REAL_DESDE).days + 1 >= MIN_ENTRENAMIENTO:
        origenes.append(o)
        o -= pd.Timedelta(days=7)
    return sorted(origenes)


def origenes_anio(y):
    """Una fecha cada 3 semanas dentro de los meses generados, con los 3 meses siguientes también generados."""
    origenes, o = [], y.index[0] + pd.Timedelta(days=MIN_ENTRENAMIENTO - 1)
    while o + pd.Timedelta(days=PRUEBA_DIAS) <= GENERADA_HASTA:
        origenes.append(o)
        o += pd.Timedelta(days=PASO_ANIO)
    return origenes


def probar(y, origenes, desde, anual=False):
    """Pronostica 12 semanas desde cada origen, entrenando desde `desde`, y compara cada bloque con lo real."""
    errores = {}
    for origen in origenes:
        historia = y[(y.index >= desde) & (y.index <= origen)]
        real = y[y.index > origen].to_numpy()[:PRUEBA_DIAS]
        for modelo, pred in pronosticar_todos(historia, PRUEBA_DIAS, anual).items():
            e = errores.setdefault(modelo, {"abs": 0.0, "real": 0.0, **{b: [] for b, _, _ in BLOQUES}})
            n = len(real)
            e["abs"] += float(np.abs(real - pred[:n]).sum())
            e["real"] += float(real.sum())
            for bloque, a, b in BLOQUES:
                r, p = real[a:b], pred[a:a + len(real[a:b])]
                if len(r) >= MIN_DIAS_BLOQUE:
                    e[bloque].append((float(p.sum()), float(r.sum())))
    tabla = {}
    for modelo, e in errores.items():
        fila = {"wape": e["abs"] / e["real"] if e["real"] > 0 else None, "origenes": len(e["mes1"])}
        medidos = []
        for bloque, _, _ in BLOQUES:
            pares = e[bloque]
            real_total = sum(r for _, r in pares)
            if pares and real_total > 0:
                fila[f"error_{bloque}"] = sum(abs(p - r) for p, r in pares) / real_total
                fila[f"max_{bloque}"] = max(abs(p - r) / r if r > 0 else 1.0 for p, r in pares)
                medidos.append(fila[f"error_{bloque}"])
            else:
                fila[f"error_{bloque}"] = fila[f"max_{bloque}"] = None
        if medidos:
            fila["error_total_medio"] = float(np.mean(medidos))
            tabla[modelo] = fila
    return tabla

# COMMAND ----------

# MAGIC %md
# MAGIC ## Pronóstico y prueba visible

# COMMAND ----------

filas_pron, filas_eval = [], []
dias_prueba = (CORTE_TS - ORIGEN_PRUEBA).days
for serie, por_sede in SERIES.items():
    for sede, y in por_sede.items():
        torneos = {REAL: probar(y, origenes_reales(), REAL_DESDE),
                   CON_HISTORIA: probar(y, origenes_reales(), y.index[0], anual=True)}
        if origenes_anio(y):
            torneos[ANIO] = probar(y, origenes_anio(y), y.index[0])
        tabla = torneos[REAL]
        elegido = min(tabla, key=lambda m: (round(tabla[m]["error_total_medio"], 3), tabla[m]["wape"] or np.inf))
        t = tabla[elegido]

        # El ganador entrena con lo mismo que se probó: solo días reales.
        real = y[y.index >= REAL_DESDE]
        pred = pronosticar_todos(real, HORIZONTE)[elegido]

        # Rango: el mayor error del ganador en cada mes del torneo, al menos 5 % y nunca más angosto que el del
        # mes anterior (el 3er mes se mide desde pocas fechas). Un mes que el torneo no pudo medir usa el anterior
        # abierto un 25 %. Los días después de la semana 12 usan el rango del 3er mes.
        rangos = []
        for bloque, _, _ in BLOQUES:
            medido = t[f"max_{bloque}"]
            if medido is None:
                rangos.append(rangos[-1] * 1.25)
            else:
                rangos.append(max(medido, 0.05, rangos[-1] if rangos else 0.0))
        dia = np.arange(HORIZONTE)
        rango = np.where(dia < 28, rangos[0], np.where(dia < 56, rangos[1], rangos[2]))
        minimo, maximo = np.clip(pred * (1 - rango), 0, None), pred * (1 + rango)

        fechas = pd.date_range(CORTE_TS + pd.Timedelta(days=1), periods=HORIZONTE, freq="D")
        base = {"serie": serie, "sede": sede}
        for fecha, valor in y.items():
            filas_pron.append({**base, "fecha": fecha.date(), "tipo": "Real", "valor": float(valor)})
        for i, fecha in enumerate(fechas):
            filas_pron.append({**base, "fecha": fecha.date(), "tipo": "Pronóstico", "valor": float(pred[i]),
                               "minimo": float(minimo[i]), "maximo": float(maximo[i]), "modelo": elegido,
                               "horizonte_dias": i + 1})

        # Prueba visible: lo que cada modelo habría dicho desde ORIGEN_PRUEBA con los días reales de entonces.
        historia = real[real.index <= ORIGEN_PRUEBA]
        if len(historia) >= MIN_ENTRENAMIENTO and dias_prueba > 0:
            fechas_prueba = pd.date_range(ORIGEN_PRUEBA + pd.Timedelta(days=1), periods=dias_prueba, freq="D")
            for modelo, p in pronosticar_todos(historia, dias_prueba).items():
                for i, fecha in enumerate(fechas_prueba):
                    filas_pron.append({**base, "fecha": fecha.date(), "tipo": "Prueba", "valor": float(p[i]),
                                       "modelo": modelo, "horizonte_dias": i + 1, "origen": ORIGEN_PRUEBA.date()})

        for prueba, resultados in torneos.items():
            for modelo, m in resultados.items():
                fila = {**base, "prueba": prueba, "modelo": modelo, "wape": m["wape"],
                        "error_mes1": m["error_mes1"], "error_mes2": m["error_mes2"], "error_mes3": m["error_mes3"],
                        "error_total_medio": m["error_total_medio"], "origenes": m["origenes"],
                        "elegido": prueba == REAL and modelo == elegido,
                        "confiabilidad": confiabilidad(m["error_total_medio"])}
                if fila["elegido"]:
                    fila.update(total_pronostico=float(pred.sum()), total_minimo=float(minimo.sum()),
                                total_maximo=float(maximo.sum()))
                filas_eval.append(fila)
            resumen = ", ".join(f"{m} {v['error_total_medio']:.1%}" for m, v in
                                sorted(resultados.items(), key=lambda x: x[1]["error_total_medio"])[:4])
            print(f"{serie} · {sede} · {prueba}: {resumen}")
        print(f"  → gana {elegido} ({t['error_total_medio']:.1%}, confianza {confiabilidad(t['error_total_medio'])}); "
              f"rango {', '.join(f'{r:.0%}' for r in rangos)}; total 3 meses {pred.sum():,.0f}")

# COMMAND ----------

# MAGIC %md
# MAGIC ## Publicación en Gold

# COMMAND ----------

def publicar(filas, tabla):
    """Anexa las filas (diccionarios por nombre de columna) con el esquema que define sql/tablas.sql."""
    ejecucion = {"fecha_corte": CORTE, "generado_en": GENERADO_EN}
    df = spark.createDataFrame([{**fila, **ejecucion} for fila in filas], spark.table(tabla).schema)
    df.write.mode("append").saveAsTable(tabla)
    return df.count()


if SOLO:
    dbutils.notebook.exit(f"Prueba pequeña de {SOLO}: {len(filas_pron)} filas de pronóstico y "
                          f"{len(filas_eval)} de evaluación sin publicar")

# Se anexa cada ejecución: así se puede comparar después cada pronóstico con lo que ocurrió.
n_pron = publicar(filas_pron, TABLA_PRONOSTICOS)
n_eval = publicar(filas_eval, TABLA_EVALUACION)
print(f"Publicadas {n_pron} filas de pronóstico y {n_eval} de evaluación, generado_en {GENERADO_EN}")

# COMMAND ----------

# MAGIC %md
# MAGIC ## Métricas en MLflow

# COMMAND ----------

try:
    import mlflow

    mlflow.set_experiment(dbutils.widgets.get("experimento"))
    with mlflow.start_run(run_name=f"pronosticos {CORTE}"):
        mlflow.log_params({"fecha_corte": str(CORTE), "horizonte_dias": HORIZONTE, "prueba_dias": PRUEBA_DIAS,
                           "real_desde": str(REAL_DESDE.date()), "origenes": len(origenes_reales())})
        for fila in filas_eval:
            if fila["elegido"]:
                clave = f"{fila['serie']}_{fila['sede']}"
                clave = clave.replace(" ", "_").replace("(", "").replace(")", "").replace("/", "")
                for metrica in ("error_total_medio", "error_mes1", "error_mes2", "error_mes3"):
                    if fila[metrica] is not None:
                        mlflow.log_metric(f"{metrica}_{clave}", fila[metrica])
    print("Métricas registradas en MLflow")
except Exception as exc:
    print("MLflow no disponible, se omiten las métricas:", exc)
