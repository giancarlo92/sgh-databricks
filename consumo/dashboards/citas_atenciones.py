"""Genera citas_atenciones.lvdash.json, el AI/BI Dashboard SGH · Citas y atenciones.

Pestañas:
- Citas: citados, atendidos, citados vs. atendidos por semana y citas perdidas por día de la semana.
- Agenda: uso de los cupos de los bloques de horario, con filtro de especialidad.
- Atenciones: profesionales, especialidades, diagnósticos, procedimientos y motivo de consulta de las atenciones
  admitidas.

Filtros globales: Fechas y Sede.
Ejecuta `python -B dashboards/citas_atenciones.py` desde consumo después de editar este archivo.
"""

from pathlib import Path


from comun import DESDE_INICIAL, ENTERO, HASTA_INICIAL, PORCENTAJE, TODAS
from lakeview import (barras_categorias, barras_horizontales, cargar_datasets, contador, escribir, filtro, nota,
                      pagina, puntos, serie_tiempo, ubicar)

DATASETS = cargar_datasets("citas_atenciones")

PARAMETROS = {
    "fechas": ("RANGO_FECHAS", (DESDE_INICIAL, HASTA_INICIAL)),
    "sede": ("STRING", TODAS),
    "especialidad": ("STRING", TODAS),
}


def paginas():
    citas = [
        nota("nota_citas", "Citas", "Citas por fecha programada dentro del rango."),
        ubicar(contador("k_citados", "ds_citas_kpis", "citados", "Citados", ENTERO), 0, 1, 1, 2),
        ubicar(contador("k_atendidos", "ds_citas_kpis", "atendidos", "Atendidos", ENTERO), 1, 1, 1, 2),
        ubicar(contador("k_tasa", "ds_citas_kpis", "tasa_atencion", "De atención", PORCENTAJE,
                        "Atendidos sobre citados"), 2, 1, 2, 2),
        ubicar(contador("k_canceladas", "ds_citas_kpis", "canceladas", "Canceladas", ENTERO), 4, 1, 1, 2),
        ubicar(contador("k_reprogramadas", "ds_citas_kpis", "reprogramadas", "Reprogramadas", ENTERO), 5, 1, 1, 2),
        ubicar(serie_tiempo("g_citas_semana", "ds_citas_semana", "semana", "citas", "Citados vs. atendidos",
                            "Citas por semana de la fecha programada", "Citas", serie="serie", leyenda="Serie",
                            etiquetas=True), 0, 3, 6, 6),
        ubicar(barras_categorias("g_citas_perdidas", "ds_citas_perdidas", "dia", "citas", "Citas perdidas por día",
                                 "Canceladas y reprogramadas de cada día de la semana en el rango", "Citas",
                                 serie="tipo", leyenda="Tipo", orden="natural-order"), 0, 9, 6, 6),
    ]
    agenda = [
        nota("nota_agenda", "Agenda", "Uso de los cupos de los bloques de horario. Los cupos cuentan hasta el día "
             "anterior a la última cita registrada."),
        ubicar(filtro("f_especialidad", "especialidad", "Especialidad", DATASETS,
                      opciones=("ds_opt_especialidades", "especialidad")), 0, 1, 2, 1),
        ubicar(contador("k_ag_cupos", "ds_ag_kpis", "cupos", "Cupos ofrecidos", ENTERO), 0, 2, 1, 2),
        ubicar(contador("k_ag_ocupados", "ds_ag_kpis", "ocupados", "Cupos ocupados", ENTERO), 1, 2, 1, 2),
        ubicar(contador("k_ag_libres", "ds_ag_kpis", "libres", "Cupos libres", ENTERO), 2, 2, 1, 2),
        ubicar(contador("k_ag_ocupacion", "ds_ag_kpis", "ocupacion", "Ocupación", PORCENTAJE), 3, 2, 2, 2),
        ubicar(contador("k_ag_sobre", "ds_ag_kpis", "sobreocupados", "Sobrecupos", ENTERO), 5, 2, 1, 2),
        ubicar(barras_horizontales("g_ag_profesionales", "ds_ag_profesionales", "profesional", "cupos",
                                   "Cupos por profesional", "Los 10 profesionales con más cupos", "Cupos",
                                   serie="estado", leyenda="Estado"), 0, 4, 3, 7),
        ubicar(barras_horizontales("g_ag_especialidades", "ds_ag_especialidades", "especialidad", "ocupacion",
                                   "Ocupación por especialidad", "Cupos ocupados sobre cupos ofrecidos", "Ocupación",
                                   formato=PORCENTAJE), 3, 4, 3, 7),
        ubicar(serie_tiempo("g_ag_semana", "ds_ag_semana", "semana", "ocupacion", "Ocupación por semana",
                            "Porcentaje de cupos ocupados", "Ocupación", formato=PORCENTAJE, eje_x="Semana"),
               0, 11, 6, 6),
    ]
    atenciones = [
        nota("nota_atenciones", "Atenciones", "Atenciones admitidas por fecha de admisión. En SGH solo la consulta "
             "oftalmológica general se cierra como atendida."),
        ubicar(barras_horizontales("g_at_profesionales", "ds_at_profesionales", "profesional", "atenciones",
                                   "Atenciones por profesional", "Atenciones en las que participó, por rol",
                                   "Atenciones", serie="rol", leyenda="Rol"), 0, 1, 3, 7),
        ubicar(barras_horizontales("g_at_especialidades", "ds_at_especialidades", "especialidad", "atenciones",
                                   "Atenciones por especialidad", "Atenciones por estado en la bandeja",
                                   "Atenciones", serie="estado", leyenda="Estado"), 3, 1, 3, 7),
        ubicar(puntos("g_at_diagnosticos", "ds_at_diagnosticos", "diagnostico", "registros",
                      "Diagnósticos", "Top 5 del periodo", "Registros"), 0, 8, 3, 6),
        ubicar(puntos("g_at_procedimientos", "ds_at_procedimientos", "procedimiento", "registros",
                      "Procedimientos", "Top 5 del periodo", "Registros"), 3, 8, 3, 6),
        ubicar(barras_horizontales("g_at_motivos", "ds_at_motivos", "motivo", "consultas",
                                   "¿Por qué consultan los pacientes?",
                                   "Motivo principal de la consulta según lo que escribió el médico, clasificado con IA",
                                   "Consultas"), 0, 14, 6, 6),
    ]
    return [pagina("citas", "Citas", citas), pagina("agenda", "Agenda", agenda),
            pagina("atenciones", "Atenciones", atenciones)]


if __name__ == "__main__":
    escribir(Path(__file__).with_name("citas_atenciones.lvdash.json"), DATASETS, PARAMETROS, paginas())
