"""Genera pacientes_cirugias.lvdash.json, el AI/BI Dashboard SGH · Pacientes y cirugías.

Pestañas:
- Pacientes: pacientes nuevos por mes, por sexo y por grupo de edad. Toda la institución: la afiliación no tiene sede.
- Cirugías: programadas, realizadas, porcentaje realizado, evolución mensual, cirujanos y duración.

Filtros globales: Fechas y Sede.
Ejecuta `python -B dashboards/pacientes_cirugias.py` desde consumo después de editar este archivo.
"""

from pathlib import Path

from comun import DESDE_INICIAL, ENTERO, HASTA_INICIAL, PORCENTAJE, TODAS
from lakeview import (barras_categorias, barras_horizontales, cargar_datasets, contador, dona, escribir, nota, pagina,
                      serie_tiempo, ubicar)

DATASETS = cargar_datasets("pacientes_cirugias")

PARAMETROS = {
    "fechas": ("RANGO_FECHAS", (DESDE_INICIAL, HASTA_INICIAL)),
    "sede": ("STRING", TODAS),
}


def paginas():
    pacientes = [
        nota("nota_pacientes", "Pacientes", "Pacientes nuevos por fecha de alta, de toda la institución: "
             "no aplica el filtro de sede."),
        ubicar(contador("k_pac_nuevos", "ds_pac_kpis", "pacientes_nuevos", "Pacientes nuevos", ENTERO), 0, 1, 2, 2),
        ubicar(contador("k_pac_mujeres", "ds_pac_kpis", "mujeres", "Mujeres", PORCENTAJE,
                        "Entre los que tienen sexo registrado"), 2, 1, 2, 2),
        ubicar(contador("k_pac_edad", "ds_pac_kpis", "edad_mediana", "Edad mediana", ENTERO,
                        "Años al momento del alta"), 4, 1, 2, 2),
        ubicar(serie_tiempo("g_pac_mes", "ds_pac_mes", "mes", "pacientes_nuevos", "Pacientes nuevos por mes",
                            "Meses del rango", "Pacientes nuevos", etiquetas=True), 0, 3, 6, 6),
        ubicar(dona("g_pac_sexo", "ds_pac_sexo", "sexo", "pacientes", "Por sexo", "Pacientes nuevos del rango",
                    "Sexo"), 0, 9, 2, 6),
        ubicar(barras_categorias("g_pac_edad", "ds_pac_edad", "grupo", "pacientes", "Por grupo de edad",
                                 "Edad al momento del alta", "Pacientes", orden="natural-order"), 2, 9, 4, 6),
    ]
    cirugias = [
        nota("nota_cirugias", "Cirugías", "Programadas por fecha programada y realizadas por fecha del parte."),
        ubicar(contador("k_cir_programadas", "ds_cir_kpis", "programadas", "Programadas", ENTERO), 0, 1, 1, 2),
        ubicar(contador("k_cir_realizadas", "ds_cir_kpis", "realizadas", "Realizadas", ENTERO), 1, 1, 1, 2),
        ubicar(contador("k_cir_porcentaje", "ds_cir_kpis", "porcentaje", "Con parte realizado", PORCENTAJE,
                        "De las programadas en el rango"), 2, 1, 2, 2),
        ubicar(contador("k_cir_duracion", "ds_cir_kpis", "duracion", "Duración mediana (min)", ENTERO,
                        "0 si no hay cirugías realizadas"), 4, 1, 2, 2),
        ubicar(serie_tiempo("g_cir_mes", "ds_cir_mes", "mes", "cirugias", "Cirugías programadas y realizadas",
                            "Evolución mensual del rango", "Cirugías", serie="serie", leyenda="Serie"), 0, 3, 6, 6),
        ubicar(barras_horizontales("g_cir_cirujanos", "ds_cir_cirujanos", "cirujano", "cirugias",
                                   "Cirugías por cirujano", "Cirugías realizadas en el rango", "Cirugías"),
               0, 9, 3, 6),
        ubicar(barras_categorias("g_cir_dias", "ds_cir_dias", "dia", "cirugias", "¿Qué día se opera?",
                                 "Cirugías realizadas según el día de la semana", "Cirugías",
                                 orden="natural-order"), 3, 9, 3, 6),
    ]
    return [pagina("pacientes", "Pacientes", pacientes), pagina("cirugias", "Cirugías", cirugias)]


if __name__ == "__main__":
    escribir(Path(__file__).with_name("pacientes_cirugias.lvdash.json"), DATASETS, PARAMETROS, paginas())
