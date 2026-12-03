"""Genera caja.lvdash.json, el AI/BI Dashboard SGH · Caja y recaudación.

Mismo alcance que el Arqueo de Caja: la sede es la de la caja y la fecha, la operativa.
Pestañas:
- Recaudación: recaudación, anulado, egresos y neto; por sede, por medio de pago y por hora.
- Cajeros: cuadre de caja, cobros por cajero, egresos por concepto y últimas anulaciones, con filtro de cajero.

Filtros globales: Fechas y Sede.
Ejecuta `python -B dashboards/caja.py` desde consumo después de editar este archivo.
"""

from pathlib import Path

from comun import DESDE_INICIAL, ENTERO, HASTA_INICIAL, MONEDA, TODAS, TODOS
from lakeview import (barras_categorias, barras_horizontales, cargar_datasets, contador, dona, escribir, filtro, nota,
                      pagina, tabla, ubicar)

DATASETS = cargar_datasets("caja")

PARAMETROS = {
    "fechas": ("RANGO_FECHAS", (DESDE_INICIAL, HASTA_INICIAL)),
    "sede": ("STRING", TODAS),
    "cajero": ("STRING", TODOS),
}


def paginas():
    recaudacion = [
        nota("nota_recaudacion", "Recaudación", "Mismo alcance que el Arqueo de Caja: la sede es la de la caja y la "
             "fecha, la operativa."),
        ubicar(contador("k_recaudacion", "ds_rec_kpis", "recaudacion", "Recaudación (S/)", MONEDA,
                        "Total cobrado"), 0, 1, 2, 2),
        ubicar(contador("k_anulado", "ds_rec_kpis", "anulado", "Anulado (S/)", MONEDA,
                        "Lo cobrado y luego anulado"), 2, 1, 1, 2),
        ubicar(contador("k_egresos", "ds_rec_kpis", "egresos", "Egresos (S/)", MONEDA), 3, 1, 1, 2),
        ubicar(contador("k_neto", "ds_rec_kpis", "neto_caja", "Neto de caja (S/)", MONEDA,
                        "Cobrado menos egresos"), 4, 1, 2, 2),
        ubicar(dona("g_rec_sede", "ds_rec_sede", "sede", "recaudacion", "Recaudación por sede",
                    "Cobros efectivos en soles", "Sede", MONEDA), 0, 3, 3, 7),
        ubicar(dona("g_rec_medios", "ds_rec_medios", "medio_pago", "importe", "Medios de pago",
                    "Importe cobrado por medio, en soles", "Medio de pago", MONEDA), 3, 3, 3, 7),
        ubicar(barras_categorias("g_rec_horas", "ds_rec_horas", "hora", "cobros", "¿A qué hora se cobra?",
                                 "Cobros registrados por hora de Lima", "Cobros", orden="natural-order"), 0, 10, 6, 6),
    ]
    cajeros = [
        nota("nota_cajeros", "Cajeros", "Cuadre, cobros, egresos y anulaciones por cajero."),
        ubicar(filtro("f_cajero", "cajero", "Cajero", DATASETS, opciones=("ds_opt_cajeros", "cajero")), 0, 1, 2, 1),
        ubicar(contador("k_caj_cobros", "ds_caj_kpis", "cobros", "Cobros registrados", ENTERO,
                        "Sin comprobantes de S/ 0"), 0, 2, 1, 2),
        ubicar(contador("k_caj_ticket", "ds_caj_kpis", "ticket", "Cobro promedio (S/)", MONEDA), 1, 2, 1, 2),
        ubicar(contador("k_caj_anulaciones", "ds_caj_kpis", "anulaciones", "Anulaciones", ENTERO), 2, 2, 1, 2),
        ubicar(contador("k_caj_ingresos", "ds_caj_kpis", "ingresos", "Ingresos de caja (S/)", MONEDA), 3, 2, 1, 2),
        ubicar(contador("k_caj_devoluciones", "ds_caj_kpis", "devoluciones", "Devoluciones (S/)", MONEDA), 4, 2, 2, 2),
        ubicar(barras_horizontales("g_caj_cuadre", "ds_caj_cuadre", "concepto", "monto", "Cuadre de caja",
                                   "Cobros e ingresos suman; egresos y devoluciones restan", "Soles",
                                   serie="operacion", leyenda="Operación", formato=MONEDA, orden="natural-order"),
               0, 4, 3, 6),
        ubicar(barras_horizontales("g_caj_cajeros", "ds_caj_cajeros", "cajero", "importe", "Cobros por cajero",
                                   "Importe cobrado según el medio de pago", "Soles", serie="medio_pago",
                                   leyenda="Medio de pago", formato=MONEDA), 3, 4, 3, 6),
        ubicar(barras_horizontales("g_caj_egresos", "ds_caj_egresos", "concepto", "importe", "Egresos por concepto",
                                   "Los 10 conceptos con más gasto", "Soles", formato=MONEDA), 0, 10, 6, 6),
        ubicar(tabla("t_caj_anulaciones", "ds_caj_anulaciones", [
            ("fecha", "Fecha"), ("comprobante", "Comprobante"), ("paciente", "Paciente"),
            ("cajero", "Cajero"), ("importe", "Importe")], "Últimas 10 anulaciones"), 0, 16, 6, 5),
    ]
    return [pagina("recaudacion", "Recaudación", recaudacion), pagina("cajeros", "Cajeros", cajeros)]


if __name__ == "__main__":
    escribir(Path(__file__).with_name("caja.lvdash.json"), DATASETS, PARAMETROS, paginas())
