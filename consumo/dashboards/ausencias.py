"""Genera ausencias.lvdash.json, el AI/BI Dashboard SGH · Ausencias.

Describe las ausencias a las citas: cuántas hubo y cómo cambian por servicio, mes, historial del paciente y
anticipación de la reserva. No predice: un modelo de ausencias por cita iría en este dashboard si se construye.
El resultado de cada cita sale de gold.agendamiento_medico.asistencia_citas, la regla única de Gold
(lakehouse/transformations/gold/sql/features.sql).

Filtros globales: Fechas y Sede.
Ejecuta `python -B dashboards/ausencias.py` desde consumo después de editar este archivo.
"""

from pathlib import Path

from comun import DESDE_INICIAL, ENTERO, HASTA_INICIAL, PORCENTAJE, TODAS
from lakeview import (barras_categorias, barras_horizontales, cargar_datasets, contador, escribir, nota, pagina,
                      serie_tiempo, ubicar)

DATASETS = cargar_datasets("ausencias")

PARAMETROS = {
    "fechas": ("RANGO_FECHAS", (DESDE_INICIAL, HASTA_INICIAL)),
    "sede": ("STRING", TODAS),
}


def paginas():
    ausencias = [
        nota("nota_ausencias", "Ausencias", "Citas no canceladas cuyo día ya pasó. Falta quien "
             "no tuvo triaje, refracción, consulta ni cobro de su cita."),
        ubicar(contador("k_au_citas", "ds_au_kpis", "citas", "Citas", ENTERO), 0, 1, 1, 2),
        ubicar(contador("k_au_ausencias", "ds_au_kpis", "ausencias", "Ausencias", ENTERO), 1, 1, 1, 2),
        ubicar(contador("k_au_tasa", "ds_au_kpis", "tasa_ausencia", "De ausencia", PORCENTAJE,
                        "Ausencias sobre citas"), 2, 1, 2, 2),
        ubicar(contador("k_au_mismo_dia", "ds_au_kpis", "reservadas_mismo_dia", "Reservadas el mismo día", PORCENTAJE,
                        "Citas creadas el mismo día de la cita"), 4, 1, 2, 2),
        ubicar(barras_horizontales("g_au_servicio", "ds_au_servicio", "servicio", "tasa_ausencia",
                                   "Ausencia por servicio", "Los 6 servicios con más citas", "Ausencia",
                                   formato=PORCENTAJE), 0, 3, 3, 7),
        ubicar(serie_tiempo("g_au_mes", "ds_au_mes", "mes", "tasa_ausencia", "Ausencia por mes",
                            "Porcentaje de citas sin asistencia", "Ausencia", formato=PORCENTAJE), 3, 3, 3, 7),
        ubicar(barras_categorias("g_au_historial", "ds_au_historial", "historial", "tasa_ausencia",
                                 "Según su historial", "Ausencias previas del paciente antes de la cita", "Ausencia",
                                 formato=PORCENTAJE, orden="natural-order"), 0, 10, 3, 6),
        ubicar(barras_categorias("g_au_anticipacion", "ds_au_anticipacion", "anticipacion", "tasa_ausencia",
                                 "Según la anticipación", "Días entre la reserva y la cita", "Ausencia",
                                 formato=PORCENTAJE, orden="natural-order"), 3, 10, 3, 6),
    ]
    return [pagina("ausencias", "Ausencias", ausencias)]


if __name__ == "__main__":
    escribir(Path(__file__).with_name("ausencias.lvdash.json"), DATASETS, PARAMETROS, paginas())
