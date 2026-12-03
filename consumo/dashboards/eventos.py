"""Genera eventos.lvdash.json, el AI/BI Dashboard SGH · Eventos en vivo.

Muestra lo que llega por el flujo de eventos (gold.eventos.recorrido_citas), cruzado con la cita real de SGH.
Pensado para leerse sin conocimientos técnicos y para la demostración en vivo: mientras corren el simulador y el
pipeline SGH - eventos, cada actualización del tablero muestra más días.
Pestañas:
- Recorrido: citas, llegadas, ausencias, esperas y coincidencia con la regla de asistencia de Gold; pasos del
  paciente (con y sin triaje registrado), cómo terminan las citas, citas por día y espera por sede.
- Pacientes: las últimas citas con paciente y médico (con la máscara de cada rol), horas de cada paso y pago en caja.

Filtros globales: Fechas (fecha real de la cita) y Sede.
Ejecuta `python -B dashboards/eventos.py` desde consumo después de editar este archivo.
"""

from pathlib import Path

from comun import DESDE_INICIAL, ENTERO, FECHA, PORCENTAJE, TODAS
from lakeview import (barras_horizontales, cargar_datasets, contador, dona, escribir, nota, pagina, serie_tiempo,
                      tabla, ubicar)

DATASETS = cargar_datasets("eventos")

# Hasta fin de año, para incluir las citas ya reservadas para diciembre.
PARAMETROS = {"fechas": ("RANGO_FECHAS", (DESDE_INICIAL, "2027-12-31")), "sede": ("STRING", TODAS)}

COLORES = {"Atendida": "#1D9E75", "No asistió": "#D85A30", "Llegó, sin consulta": "#EF9F27",
           "Cancelada": "#888780", "Reservada": "#85B7EB"}


def colores(widget, mapa):
    """Colores fijos por valor de la leyenda."""
    widget["spec"]["encodings"]["color"]["scale"]["mappings"] = [{"value": v, "color": c} for v, c in mapa.items()]
    return widget


def espera():
    """Minutos típicos de cada tramo por sede, un tramo al lado del otro y con su valor."""
    w = barras_horizontales("g_espera", "ds_ev_espera_sede", "sede", "minutos", "Espera por sede",
                            "Minutos típicos de los pacientes atendidos (la mitad espera menos)", "Minutos",
                            serie="tramo", leyenda="Tramo", formato=ENTERO, orden="natural-order")
    w["spec"]["mark"] = {"layout": "group"}
    w["spec"]["encodings"]["label"] = {"show": True}
    return colores(w, {"1 Hasta el triaje": "#85B7EB", "2 Del triaje a la consulta": "#185FA5"})


def pasos_paciente():
    """Reservaron, llegaron y terminaron la consulta: cada barra es parte de la anterior. Las dos últimas se parten
    en con triaje y sin triaje registrado, para no esconder las consultas sin triaje."""
    w = barras_horizontales("g_recorrido", "ds_ev_recorrido", "paso", "pacientes", "Recorrido del paciente",
                            "Cuántos llegan a cada paso. En naranja, sin triaje registrado: varios servicios no lo "
                            "registran en SGH", "Pacientes", serie="triaje", leyenda="Triaje", formato=ENTERO,
                            orden="natural-order")
    w["spec"]["encodings"]["label"] = {"show": True}
    return colores(w, {"Reservaron": "#888780", "Con triaje": "#185FA5", "Sin triaje registrado": "#EF9F27"})


def paginas():
    recorrido = [
        nota("nota_recorrido", "Eventos en vivo", "Cada cita llega como eventos: reserva, llegada, triaje y consulta. "
             "Este tablero no se actualiza solo: pulsa ↻ (arriba a la derecha) para ver lo último que llegó o para verlo vacío "
             "después de vaciar los eventos. Coincide con SGH: los eventos dicen lo mismo que SGH sobre si el paciente vino "
             "(triaje, refracción, consulta o un pago en caja)."),
        ubicar(contador("k_citas", "ds_ev_kpis", "citas", "Citas", ENTERO), 0, 1, 1, 2),
        ubicar(contador("k_llegaron", "ds_ev_kpis", "llegaron", "Llegaron", ENTERO), 1, 1, 1, 2),
        ubicar(contador("k_ausentes", "ds_ev_kpis", "no_asistieron", "No asistieron", ENTERO), 2, 1, 1, 2),
        ubicar(contador("k_triaje", "ds_ev_kpis", "espera_triaje", "Minutos hasta el triaje", ENTERO), 3, 1, 1, 2),
        ubicar(contador("k_consulta", "ds_ev_kpis", "espera_consulta", "Minutos hasta la consulta", ENTERO),
               4, 1, 1, 2),
        ubicar(contador("k_coincide", "ds_ev_kpis", "coincide", "Coincide con SGH", PORCENTAJE), 5, 1, 1, 2),
        ubicar(pasos_paciente(), 0, 3, 3, 6),
        ubicar(colores(dona("g_resultado", "ds_ev_resultado", "resultado", "citas", "¿Cómo terminan las citas?",
                            "Reservada: su día aún no llega", "Resultado", ENTERO), COLORES), 3, 3, 3, 6),
        ubicar(colores(serie_tiempo("g_dias", "ds_ev_dias", "fecha", "citas", "Citas por día",
                                    "Según cómo terminaron", "Citas", serie="resultado", leyenda="Resultado",
                                    tipo="bar", formato=ENTERO), COLORES), 0, 9, 6, 6),
        ubicar(espera(), 0, 15, 6, 6),
    ]
    pacientes = [
        nota("nota_pacientes", "Pacientes", "Las 300 citas con el paso más reciente, con la hora de cada paso y lo "
             "que dice SGH de la misma cita."),
        ubicar(tabla("t_pacientes", "ds_ev_pacientes", [
            ("fecha", "Fecha"), ("sede", "Sede"), ("paciente", "Paciente"), ("medico", "Médico"), ("llego", "Llegó"), ("triaje", "Triaje"), ("consulta", "Consulta"),
            ("resultado", "Resultado"), ("pago", "Pagó en caja"), ("estado_sgh", "Estado en SGH")],
            "Últimas citas"), 0, 1, 6, 20),
    ]
    return [pagina("recorrido", "Recorrido", recorrido), pagina("pacientes", "Pacientes", pacientes)]


if __name__ == "__main__":
    escribir(Path(__file__).with_name("eventos.lvdash.json"), DATASETS, PARAMETROS, paginas())
