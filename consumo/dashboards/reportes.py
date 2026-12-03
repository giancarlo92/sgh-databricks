"""Genera reportes.lvdash.json, el AI/BI Dashboard con los reportes operativos de SGH.

Una página por reporte, con las columnas y los filtros de la pantalla de Reportes de SGH
(src/app/pages/reports del frontend):

- Economía: Arqueo de caja diario, Balance general por sede y Contratos de montura.
- Citas: Citas por especialidad.
- Farmacia: Kardex, Ventas del día, Stock de medicamentos, Medicamentos próximos a vencer
  e Historial de medicamentos.
- Atenciones: Campaña de catarata y pterigión.

Filtros globales: Fechas (rango) y Sede. Cada página agrega los suyos: cajero, especialidad,
almacén, producto, búsqueda, riesgo o paciente.

Ejecuta `python -B dashboards/reportes.py` desde consumo después de editar este archivo.
"""

from pathlib import Path

from comun import DESDE_INICIAL, HASTA_INICIAL, MONEDA, TODAS, TODOS
from lakeview import cargar_datasets, contador, escribir, filtro as filtro_tablero, pagina, tabla, texto, ubicar

DATASETS = cargar_datasets("reportes")

PARAMETROS = {
    "fechas": ("RANGO_FECHAS", (DESDE_INICIAL, HASTA_INICIAL)),
    "sede": ("STRING", TODAS),
    "cajero": ("STRING", TODOS),
    "especialidad": ("STRING", TODAS),
    "almacen_kardex": ("STRING", TODOS),
    "producto_kardex": ("STRING", TODOS),
    "almacen_ventas": ("STRING", TODOS),
    "almacen_stock": ("STRING", TODOS),
    "almacen_venc": ("STRING", TODOS),
    "buscar_stock": ("STRING", ""),
    "buscar_venc": ("STRING", ""),
    "riesgo": ("STRING", TODOS),
    "paciente": ("STRING", ""),
}


def filtro(nombre, parametro, titulo, tipo="filter-single-select", opciones=None):
    """Filtro ligado al parámetro en todos los datasets de Reportes que lo usan."""
    return filtro_tablero(nombre, parametro, titulo, DATASETS, tipo, opciones)


def nota(nombre, seccion, titulo, detalle):
    return ubicar(texto(nombre, [f"**{seccion} · {titulo}** · {detalle}\n"]), 0, 0, 6, 1)


def paginas_arqueo(prefijo, seccion, titulo, detalle, por_cajero):
    p = prefijo
    layout = [nota(f"nota_{p}", seccion, titulo, detalle)]
    y = 1
    if por_cajero:
        layout.append(ubicar(filtro("f_cajero", "cajero", "Cajero", opciones=("ds_opt_cajeros", "cajero")), 0, y, 2, 1))
        y += 1
    for i, (col, tit) in enumerate((("pagados", "Pagados (S/)"), ("ingresos", "Ingresos (S/)"),
                                    ("anulados", "Anuladas (S/)"), ("egresos", "Egresos (S/)"),
                                    ("devoluciones", "Devoluciones (S/)"), ("total_general", "Total recaudado (S/)"))):
        layout.append(ubicar(contador(f"k_{p}_{col}", f"ds_{p}_kpis", col, tit, MONEDA), i, y, 1, 2))
    y += 2
    if por_cajero:
        layout.append(ubicar(tabla(f"t_{p}_movimientos", f"ds_{p}_movimientos", [
            ("fecha", "Fecha"), ("hora", "Hora"), ("tipo", "Tipo"), ("documento", "N° Doc."),
            ("paciente", "Pac./Comp."), ("tipo_pago", "Tipo pago"), ("sub_total", "Sub total"),
            ("total", "Total"), ("estado", "Est."), ("cajero", "Cajero"), ("sede", "Sede")],
            "Movimientos", "Comprobantes y cuotas cobrados y comprobantes anulados"), 0, y, 6, 8))
        y += 8
    else:
        layout.append(ubicar(tabla(f"t_{p}_cajeros", f"ds_{p}_cajeros", [
            ("sede", "Sede"), ("cajero", "Cajero"), ("cobrado", "Cobrado"), ("ingresos", "Ingresos"),
            ("anulado", "Anulado"), ("egresos", "Egresos"), ("devoluciones", "Devoluciones"), ("neto", "Neto")],
            "Consolidado por cajero", "Todos los cajeros de la sede con las reglas del Arqueo"), 0, y, 6, 6))
        y += 6
    layout.append(ubicar(tabla(f"t_{p}_resumen", f"ds_{p}_resumen", [
        ("seccion", "Sección"), ("detalle", "Detalle"), ("cantidad", "Cant"), ("total", "Total S/")],
        "Cuadro de resumen", "Pagados, ingresos, anuladas, egresos y devoluciones"), 0, y, 3, 9))
    layout.append(ubicar(tabla(f"t_{p}_medios", f"ds_{p}_medios", [("medio_pago", "Tipo de pago"), ("total", "Total S/")],
                               "Consolidado por tipo de pago"), 3, y, 3, 4))
    layout.append(ubicar(tabla(f"t_{p}_cuadre", f"ds_{p}_cuadre", [
        ("concepto", "Concepto"), ("operacion", "Operación"), ("monto", "Monto S/")],
        "Cuadre de caja", "Total recaudado = cobros + ingresos − egresos − devoluciones"), 3, y + 4, 3, 5))
    return layout


def paginas():
    salida = [
        pagina("arqueo", "Arqueo de caja", paginas_arqueo(
            "arq", "Economía", "Arqueo de caja diario",
            "Movimientos de caja por fecha operativa y sede de la caja; filtra por cajero.", True)),
        pagina("balance", "Balance por sede", paginas_arqueo(
            "bal", "Economía", "Balance general por sede",
            "Consolida todos los cajeros de la sede con las mismas reglas del Arqueo.", False)),
    ]

    salida.append(pagina("contratos", "Contratos de montura", [
        nota("nota_con", "Economía", "Contratos de montura", "Contratos por fecha de emisión y sede."),
        ubicar(contador("k_con_generado", "ds_con_kpis", "importe_generado", "Generado (S/)", MONEDA,
                        "Contratos activos"), 0, 1, 2, 2),
        ubicar(contador("k_con_pagado", "ds_con_kpis", "importe_pagado", "Pagado (S/)", MONEDA,
                        "Preventa cobrada"), 2, 1, 2, 2),
        ubicar(contador("k_con_saldo", "ds_con_kpis", "saldo", "Saldo (S/)", MONEDA,
                        "Generado menos pagado"), 4, 1, 2, 2),
        ubicar(tabla("t_con_detalle", "ds_con_detalle", [
            ("fecha", "Fecha"), ("numero_contrato", "N° Contrato"), ("paciente", "Paciente"),
            ("documento", "Documento"), ("total", "Total"), ("descuento", "Dscto."), ("a_cuenta", "A cuenta"),
            ("saldo", "Saldo"), ("estado", "Est."), ("sede", "Sede")], "Contratos"), 0, 3, 6, 9),
    ]))

    salida.append(pagina("citas", "Citas por especialidad", [
        nota("nota_cit", "Citas", "Citas por especialidad", "Atenciones con cita por fecha programada, agrupadas por médico."),
        ubicar(filtro("f_especialidad", "especialidad", "Especialidad",
                      opciones=("ds_opt_especialidades", "especialidad")), 0, 1, 2, 1),
        ubicar(contador("k_cit_total", "ds_cit_kpis", "citas", "Citas"), 2, 1, 2, 2),
        ubicar(contador("k_cit_costo", "ds_cit_kpis", "costo", "Costo (S/)", MONEDA), 4, 1, 2, 2),
        ubicar(tabla("t_cit_detalle", "ds_cit_detalle", [
            ("medico", "Médico"), ("fecha", "Fecha"), ("hora", "Hora"), ("numero_historia", "N° Historia"),
            ("paciente", "Paciente"), ("telefono", "Teléfono"), ("consultorio", "Consultorio"),
            ("estado", "Estado"), ("servicio", "Servicio"), ("costo", "Costo"), ("especialidad", "Especialidad")],
            "Citas"), 0, 3, 6, 10),
    ]))

    salida.append(pagina("kardex", "Kardex", [
        nota("nota_kar", "Farmacia", "Kardex", "Movimientos del producto con saldo acumulado; elige almacén y producto."),
        ubicar(filtro("f_almacen_kardex", "almacen_kardex", "Almacén / Farmacia",
                      opciones=("ds_opt_almacenes", "almacen")), 0, 1, 3, 1),
        ubicar(filtro("f_producto_kardex", "producto_kardex", "Producto",
                      opciones=("ds_opt_productos", "producto")), 3, 1, 3, 1),
        ubicar(tabla("t_kar_detalle", "ds_kar_detalle", [
            ("fecha", "Fecha"), ("registro", "N° Registro"), ("tipo_documento", "Tipo doc."),
            ("numero_documento", "N° doc."), ("concepto", "Concepto"), ("origen_destino", "Origen/Destino"),
            ("lote", "Lote"), ("fecha_vencimiento", "F. Vencimiento"), ("entradas", "Ingresos"),
            ("salidas", "Salidas"), ("saldo", "Saldo"), ("producto", "Producto"), ("almacen", "Almacén")],
            "Movimientos del producto"), 0, 2, 6, 11),
    ]))

    salida.append(pagina("ventas", "Ventas del día", [
        nota("nota_ven", "Farmacia", "Ventas del día", "Ventas cobradas en caja por fecha de cobranza."),
        ubicar(filtro("f_almacen_ventas", "almacen_ventas", "Almacén / Farmacia",
                      opciones=("ds_opt_almacenes", "almacen")), 0, 1, 2, 1),
        ubicar(contador("k_ven_operaciones", "ds_ven_kpis", "operaciones", "Operaciones"), 2, 1, 2, 2),
        ubicar(contador("k_ven_total", "ds_ven_kpis", "total", "Total cobrado (S/)", MONEDA), 4, 1, 2, 2),
        ubicar(tabla("t_ven_detalle", "ds_ven_detalle", [
            ("preventa", "Preventa"), ("comprobante", "Nro. comprobante"), ("cajero", "Cajero"),
            ("paciente", "Paciente"), ("fecha_cobranza", "Fecha cobranza"), ("hora", "Hora"),
            ("total", "Total"), ("almacen", "Almacén")], "Ventas cobradas en caja"), 0, 3, 6, 10),
    ]))

    salida.append(pagina("stock", "Stock", [
        nota("nota_sto", "Farmacia", "Stock de medicamentos", "Saldo al último corte completo de inventario; las fechas no aplican."),
        ubicar(filtro("f_almacen_stock", "almacen_stock", "Almacén / Farmacia",
                      opciones=("ds_opt_almacenes", "almacen")), 0, 1, 2, 1),
        ubicar(filtro("f_buscar_stock", "buscar_stock", "Buscar por código o nombre", tipo="filter-text-entry"), 2, 1, 2, 1),
        ubicar(contador("k_sto_unidades", "ds_sto_kpis", "stock", "Unidades en stock"), 4, 1, 2, 2),
        ubicar(tabla("t_sto_detalle", "ds_sto_detalle", [
            ("codigo", "Código"), ("producto", "Producto"), ("presentacion", "Presentación"),
            ("stock", "Stock"), ("almacen", "Almacén"), ("inventario_al", "Inventario al")],
            "Saldo actual por almacén"), 0, 3, 6, 10),
    ]))

    salida.append(pagina("vencimientos", "Próximos a vencer", [
        nota("nota_vto", "Farmacia", "Medicamentos próximos a vencer",
             "Lotes con saldo al último corte. Crítico 0–89 días, medio 90–179 y preventivo 180 o más."),
        ubicar(filtro("f_almacen_venc", "almacen_venc", "Almacén / Farmacia",
                      opciones=("ds_opt_almacenes", "almacen")), 0, 1, 2, 1),
        ubicar(filtro("f_buscar_venc", "buscar_venc", "Buscar por código o nombre", tipo="filter-text-entry"), 2, 1, 2, 1),
        ubicar(filtro("f_riesgo", "riesgo", "Riesgo", opciones=("ds_opt_riesgo", "riesgo")), 4, 1, 2, 1),
        ubicar(tabla("t_vto_detalle", "ds_vto_detalle", [
            ("codigo", "Código"), ("producto", "Producto"), ("presentacion", "Presentación"), ("lote", "Lote"),
            ("stock", "Stock"), ("fecha_vencimiento", "Fec. vencimiento"), ("dias_restantes", "Días restantes"),
            ("riesgo", "Riesgo"), ("almacen", "Almacén")], "Control de vencimientos"), 0, 2, 6, 11),
    ]))

    salida.append(pagina("historial", "Historial de medicamentos", [
        nota("nota_his", "Farmacia", "Historial de medicamentos",
             "Consumo despachado al paciente. Busca por N° de historia, documento o nombre."),
        ubicar(filtro("f_paciente", "paciente", "Paciente (historia, documento o nombre)",
                      tipo="filter-text-entry"), 0, 1, 3, 1),
        ubicar(contador("k_his_total", "ds_his_kpis", "total", "Total despachado (S/)", MONEDA), 3, 1, 3, 2),
        ubicar(tabla("t_his_detalle", "ds_his_detalle", [
            ("numero_historia", "N° Historia"), ("paciente", "Paciente"), ("fecha", "Fecha"),
            ("documento", "Doc. número"), ("codigo", "Código"), ("producto", "Producto"),
            ("cantidad", "Cantidad"), ("precio", "Precio"), ("total", "Total"), ("almacen", "Almacén")],
            "Despachos"), 0, 3, 6, 10),
    ]))

    salida.append(pagina("campana", "Campaña catarata y pterigión", [
        nota("nota_cam", "Atenciones", "Campaña de catarata y pterigión",
             "Pacientes diagnosticados en el rango por su última atención; sin los códigos de seguimiento Z48 y H59."),
        ubicar(contador("k_cam_pacientes", "ds_cam_kpis", "pacientes", "Pacientes"), 0, 1, 2, 2),
        ubicar(tabla("t_cam_detalle", "ds_cam_detalle", [
            ("numero_historia", "N° Historia"), ("paciente", "Paciente"), ("documento", "Documento"),
            ("edad", "Edad"), ("telefono", "Teléfono"), ("email", "Email"), ("ojo", "Ojo"),
            ("diagnostico", "Diagnóstico"), ("ultima_atencion", "Últ. atención"), ("medico", "Médico"),
            ("sede", "Sede")], "Pacientes diagnosticados"), 0, 3, 6, 10),
    ]))

    filtros = [
        ubicar(filtro("f_fechas", "fechas", "Fechas", tipo="filter-date-range-picker"), 0, 0, 1, 1),
        ubicar(filtro("f_sede", "sede", "Sede", opciones=("ds_opt_sedes", "sede")), 0, 1, 1, 1),
    ]
    salida.append({"name": "filtros", "displayName": "Filtros", "pageType": "PAGE_TYPE_GLOBAL_FILTERS",
                   "layout": filtros})
    return salida


def main():
    escribir(Path(__file__).with_name("reportes.lvdash.json"), DATASETS, PARAMETROS, paginas())


if __name__ == "__main__":
    main()
