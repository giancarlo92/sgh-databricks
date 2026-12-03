-- Definiciones de métricas para aplicar en SQL Warehouse después del pipeline Gold.
CREATE OR REPLACE VIEW gold.farmacia.kpi_ventas_farmacia
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
source: gold.farmacia.fact_venta_farmacia
filter: es_completada
comment: "Ventas completadas por fecha de venta. Los cobros por fecha de cobranza se consultan en Ventas del Día."
dimensions:
  - name: fecha_operativa
    expr: fecha_operativa
    comment: "Día de Lima de la venta"
  - name: sede_id
    expr: sede_id
    comment: "Sede del almacén vigente en la venta; antes del 25/11/2026, la de su primera versión observada. Para agrupar por la sede de hoy use sede_actual_id."
  - name: sede_actual_id
    expr: sede_id_actual
    comment: "Sede actual del almacén que vendió. Es la sede para las ventas por sede. Une con dim_sede.sede_id."
  - name: farmacia_id
    expr: farmacia_id
    comment: "Farmacia o almacén que vendió"
  - name: tipo_venta_id
    expr: tipo_venta_id
    comment: "Tipo de venta"
measures:
  - name: ventas
    expr: COUNT(1)
    comment: "Ventas completadas"
  - name: importe_ventas
    expr: SUM(importe_venta)
    comment: "Soles de las ventas completadas"
  - name: ticket_medio
    expr: TRY_DIVIDE(MEASURE(importe_ventas), MEASURE(ventas))
    comment: "Importe promedio por venta completada en el periodo consultado"
$$;

CREATE OR REPLACE VIEW gold.farmacia.kpi_lineas_venta
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
source: gold.farmacia.fact_venta_linea
filter: es_completada
comment: "Unidades e importes al grano de la línea de dispensación"
dimensions:
  - name: fecha_operativa
    expr: fecha_operativa
    comment: "Día de Lima de la venta"
  - name: sede_id
    expr: sede_id
    comment: "Sede del almacén vigente en la venta, la misma de kpi_ventas_farmacia.sede_id. La sede de hoy está en kpi_ventas_farmacia.sede_actual_id."
  - name: farmacia_id
    expr: farmacia_id
    comment: "Farmacia o almacén que vendió"
  - name: producto_id
    expr: producto_id
    comment: "Producto. Une con dim_producto.producto_id para el nombre"
measures:
  - name: unidades_dispensadas
    expr: SUM(unidades)
    comment: "Unidades vendidas en ventas completadas"
  - name: importe_lineas
    expr: SUM(importe_linea)
    comment: "Soles de las líneas de ventas completadas"
$$;

CREATE OR REPLACE VIEW gold.farmacia.kpi_stock_medicamentos
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
source: gold.farmacia.stock_corte
filter: "es_ultimo_corte_completo AND producto_activo AND (grano = 'producto' OR (grano = 'lote' AND unidades > 0 AND fecha_vencimiento IS NOT NULL))"
comment: "Stock por producto y riesgo por lote en el último corte completo de inventario"
dimensions:
  - name: fecha_operativa
    expr: fecha_operativa
    comment: "Día del último corte completo de inventario"
  - name: sede_id
    expr: sede_id
    comment: "Sede. Une con dim_sede.sede_id para el nombre"
  - name: almacen_id
    expr: almacen_id
    comment: "Almacén"
  - name: producto_id
    expr: producto_id
    comment: "Producto. Une con dim_producto.producto_id para el nombre"
  - name: grano
    expr: grano
    comment: "producto (totales por producto) o lote (detalle por lote)"
  - name: nivel_riesgo
    expr: nivel_riesgo
    comment: "Riesgo de vencimiento del lote: critical menos de 90 días, medium 90 a 179, preventive 180 o más"
  - name: es_vencido
    expr: es_vencido
    comment: "El lote ya venció"
measures:
  - name: unidades_existentes
    expr: "SUM(unidades) FILTER (WHERE grano = 'producto')"
    comment: "Unidades en existencia por producto en el último corte"
  - name: existencias_bajo_minimo
    expr: "COUNT(1) FILTER (WHERE grano = 'producto' AND bajo_stock_minimo)"
    comment: "Cada combinación de almacén y producto por debajo de su mínimo cuenta una vez"
  - name: lotes_con_existencia
    expr: "COUNT(1) FILTER (WHERE grano = 'lote')"
    comment: "Lotes con existencia en el último corte"
  - name: unidades_por_lote
    expr: "SUM(unidades) FILTER (WHERE grano = 'lote')"
    comment: "Unidades contadas por lote. Es la medida para vencimientos y nivel_riesgo"
$$;

CREATE OR REPLACE VIEW gold.farmacia.kpi_contratos_montura
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
source: gold.farmacia.contratos_montura
comment: "Importes de contratos con control de preventas cobradas múltiples"
dimensions:
  - name: fecha_emision
    expr: fecha_emision
    comment: "Fecha de emisión del contrato"
  - name: sede_id
    expr: sede_id
    comment: "Sede. Une con dim_sede.sede_id para el nombre"
  - name: estado
    expr: estado
    comment: "Anulado, Cobrada, Con pre-venta o Pendiente"
measures:
  - name: contratos_por_conciliar
    expr: COUNT_IF(es_activo AND varias_preventas_cobradas)
    comment: "Contratos activos con más de una preventa cobrada"
  - name: total_generado
    expr: COALESCE(SUM(importe_generado), 0)
    comment: "Soles de los contratos activos"
  - name: total_pagado
    expr: CASE WHEN COUNT_IF(es_activo AND varias_preventas_cobradas) = 0 THEN COALESCE(SUM(importe_pagado), 0) END
    comment: "Soles pagados por preventa. Vacío si hay contratos por conciliar"
  - name: saldo_resumen
    expr: MEASURE(total_generado) - MEASURE(total_pagado)
    comment: "Generado menos pagado, en soles"
$$;
