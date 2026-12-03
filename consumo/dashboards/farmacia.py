"""Genera farmacia.lvdash.json, el AI/BI Dashboard SGH · Farmacia.

Pestañas:
- Ventas: ventas completadas, top 10 por unidades, evolución y día de la semana, con filtros de almacén y tipo.
- Inventario: existencia y valor al cierre del rango, entradas, salidas y productos que se agotan, con filtro de almacén.
- Vencimientos y stock: lotes por vencer y productos bajo el mínimo al último corte completo de inventario.

Filtros globales: Fechas y Sede.
Ejecuta `python -B dashboards/farmacia.py` desde consumo después de editar este archivo.
"""

from pathlib import Path

from comun import DESDE_INICIAL, ENTERO, FECHA, HASTA_INICIAL, MONEDA, TODAS, TODOS
from lakeview import (barras_categorias, barras_horizontales, cargar_datasets, contador, escribir, filtro, nota,
                      pagina, puntos, serie_tiempo, tabla, ubicar)

DATASETS = cargar_datasets("farmacia")

PARAMETROS = {
    "fechas": ("RANGO_FECHAS", (DESDE_INICIAL, HASTA_INICIAL)),
    "sede": ("STRING", TODAS),
    "almacen_ventas": ("STRING", TODOS),
    "tipo_producto": ("STRING", "Medicamento"),
    "almacen_inv": ("STRING", TODOS),
}


def f(nombre, parametro, titulo, opciones):
    return filtro(nombre, parametro, titulo, DATASETS, opciones=opciones)


def paginas():
    ventas = [
        nota("nota_ventas", "Ventas", "Ventas completadas por fecha. El ranking ordena por unidades vendidas, "
             "no por importe."),
        ubicar(f("f_almacen_ventas", "almacen_ventas", "Almacén", ("ds_opt_almacenes", "almacen")), 0, 1, 2, 1),
        ubicar(f("f_tipo_producto", "tipo_producto", "Tipo", ("ds_opt_tipos", "tipo")), 2, 1, 2, 1),
        ubicar(contador("k_vf_ventas", "ds_vf_kpis", "ventas", "Ventas", ENTERO), 0, 2, 1, 2),
        ubicar(contador("k_vf_unidades", "ds_vf_kpis", "unidades", "Unidades vendidas", ENTERO), 1, 2, 2, 2),
        ubicar(contador("k_vf_importe", "ds_vf_kpis", "importe", "Importe vendido (S/)", MONEDA), 3, 2, 2, 2),
        ubicar(contador("k_vf_ticket", "ds_vf_kpis", "ticket", "Ticket medio (S/)", MONEDA), 5, 2, 1, 2),
        ubicar(barras_horizontales("g_vf_top", "ds_vf_top", "producto", "unidades", "Top 10 más vendidos",
                                   "Unidades vendidas en el rango", "Unidades"), 0, 4, 3, 7),
        ubicar(serie_tiempo("g_vf_semana", "ds_vf_semana", "semana", "unidades", "Unidades vendidas por semana",
                            None, "Unidades", tipo="bar", eje_x="Semana"), 3, 4, 3, 7),
        ubicar(barras_categorias("g_vf_dias", "ds_vf_dias", "dia", "unidades", "¿Qué día se vende más?",
                                 "Unidades vendidas según el día de la semana", "Unidades", orden="natural-order"),
               0, 11, 6, 5),
        ubicar(tabla("t_vf_top", "ds_vf_top", [
            ("producto", "Producto"), ("unidades", "Unidades"), ("ventas", "Ventas"), ("importe", "Importe (S/)")],
            "Top 10 en detalle"), 0, 16, 6, 5),
    ]
    inventario = [
        nota("nota_inventario", "Inventario", "Existencia al cierre del rango (fecha Hasta), calculada con el kardex, "
             "y movimientos del rango. El valor usa el precio de compra."),
        ubicar(f("f_almacen_inv", "almacen_inv", "Almacén", ("ds_opt_almacenes", "almacen")), 0, 1, 2, 1),
        ubicar(contador("k_inv_valor", "ds_inv_kpis", "valor", "Stock valorizado (S/)", MONEDA,
                        "Existencia por precio de compra"), 0, 2, 2, 2),
        ubicar(contador("k_inv_productos", "ds_inv_kpis", "productos", "Productos con stock", ENTERO), 2, 2, 1, 2),
        ubicar(contador("k_inv_entradas", "ds_inv_kpis", "entradas", "Unidades que entraron", ENTERO), 3, 2, 1, 2),
        ubicar(contador("k_inv_salidas", "ds_inv_kpis", "salidas", "Unidades que salieron", ENTERO), 4, 2, 2, 2),
        ubicar(barras_horizontales("g_inv_valor", "ds_inv_valor", "almacen", "valor", "Dinero inmovilizado por almacén",
                                   "Stock valorizado al cierre del rango", "Soles", formato=MONEDA), 0, 4, 3, 6),
        ubicar(serie_tiempo("g_inv_salidas_semana", "ds_inv_salidas", "semana", "unidades", "Salidas por semana",
                            "Unidades que salieron según el concepto", "Unidades", serie="concepto",
                            leyenda="Concepto", tipo="bar", eje_x="Semana"), 3, 4, 3, 6),
        ubicar(barras_horizontales("g_inv_salidas", "ds_inv_top_salidas", "producto", "salidas",
                                   "Top 10 productos con más salidas", "Unidades que salieron en el rango", "Unidades"),
               0, 10, 3, 7),
        ubicar(barras_horizontales("g_inv_conceptos", "ds_inv_conceptos", "concepto", "movimientos",
                                   "Movimientos por concepto",
                                   "Documentos registrados; una distribución sale de un almacén y entra en otro",
                                   "Movimientos", serie="movimiento", leyenda="Movimiento"), 3, 10, 3, 7),
        ubicar(tabla("t_inv_agotamiento", "ds_inv_agotamiento", [
            ("producto", "Producto"), ("almacen", "Almacén"), ("existencia", "Existencia"),
            ("vendidas_30d", "Vendidas 30 días"), ("dias_cobertura", "Días de cobertura")],
            "Se agotan en menos de 30 días", "Existencia al cierre del rango y ventas de sus últimos 30 días"),
            0, 17, 6, 5),
    ]
    alertas = [
        nota("nota_alertas", "Vencimientos y stock", "Estado actual del inventario al último corte completo. "
             "Solo aplica el filtro de sede; las fechas no cambian estas cifras."),
        ubicar(contador("k_inventario_al", "ds_alerta_kpis", "inventario_al", "Inventario al", FECHA,
                        "Último corte completo"), 0, 1, 2, 2),
        ubicar(contador("k_con_alerta", "ds_alerta_kpis", "con_alerta", "Con alerta", ENTERO,
                        "Con ventas en 90 días"), 2, 1, 1, 2),
        ubicar(contador("k_lotes_por_vencer", "ds_alerta_kpis", "lotes_por_vencer", "Lotes por vencer", ENTERO,
                        "Menos de 90 días"), 3, 1, 1, 2),
        ubicar(contador("k_lotes_vencidos", "ds_alerta_kpis", "lotes_vencidos", "Lotes vencidos", ENTERO,
                        "Medicamentos con existencia"), 4, 1, 2, 2),
        ubicar(puntos("g_vencimientos", "ds_alerta_vencimientos", "producto", "dias_restantes", "Próximos vencimientos",
                      "Lote más próximo de cada medicamento", "Días para vencer · Horizonte de 180 días",
                      serie="riesgo", leyenda="Riesgo", orden="x", dominio=(0, 180)), 0, 3, 3, 7),
        ubicar(puntos("g_stock_minimo", "ds_alerta_minimo", "producto", "unidades", "Productos bajo stock mínimo",
                      "Disponible frente al mínimo", "Unidades", serie="serie", leyenda="Serie", orden=None),
               3, 3, 3, 7),
    ]
    return [pagina("ventas", "Ventas", ventas), pagina("inventario", "Inventario", inventario),
            pagina("alertas", "Vencimientos y stock", alertas)]


if __name__ == "__main__":
    escribir(Path(__file__).with_name("farmacia.lvdash.json"), DATASETS, PARAMETROS, paginas())
