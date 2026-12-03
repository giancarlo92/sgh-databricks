-- Ejecutar en un SQL warehouse una vez publicadas las vistas del pipeline.
-- Los saldos de cuotas se agregan directamente en gold.economia.cuotas_corte para una fecha de corte.
CREATE OR REPLACE VIEW gold.economia.metricas_caja
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
comment: "Recaudación, anulaciones y egresos con el alcance del Arqueo. El neto resta los egresos activos."
source: gold.economia.fact_movimientos_caja
filter: source.es_movimiento_arqueo
dimensions:
  - name: fecha_operativa
    expr: source.fecha_operativa
    comment: "Día de Lima del movimiento de caja"
  - name: sede_id
    expr: source.sede_id
    comment: "Sede de la caja según la vigencia observada al momento del movimiento. Vacía si no hay versión observada: para agrupar por sede use sede_reporte_id."
  - name: sede_reporte_id
    expr: source.sede_reporte_id
    comment: "Sede vigente de la caja utilizada por Arqueo y Balance. Es la sede para la recaudación por sede. Une con dim_sede.sede_id."
  - name: tipo_movimiento
    expr: source.tipo_movimiento
    comment: "cobro_comprobante, cobro_cuota, anulacion, egreso, ingreso o devolucion"
  - name: tipo_comprobante
    expr: source.tipo_comprobante
    comment: "Boleta, Factura, Ticket o Nota de crédito"
  - name: cajero_id
    expr: source.cajero_id
    comment: "Usuario que registró. Une con dim_profesional.profesional_id para el nombre"
measures:
  - name: comprobantes_cobrados
    expr: COUNT(*) FILTER (WHERE source.tipo_movimiento = 'cobro_comprobante')
    comment: "Comprobantes cobrados sin anular"
  - name: cuotas_cobradas
    expr: COUNT(*) FILTER (WHERE source.tipo_movimiento = 'cobro_cuota')
    comment: "Cantidad de cuotas de planes de pago cobradas, no soles. Los soles cobrados por cuotas son recaudacion con tipo_movimiento = 'cobro_cuota'"
  - name: comprobantes_anulados
    expr: COUNT(*) FILTER (WHERE source.tipo_movimiento = 'anulacion')
    comment: "Comprobantes anulados"
  - name: egresos
    expr: COUNT(*) FILTER (WHERE source.tipo_movimiento = 'egreso')
    comment: "Cantidad de egresos de caja"
  - name: recaudacion
    expr: "COALESCE(SUM(source.importe_cobrado), 0)"
    comment: "Soles cobrados en caja por comprobantes y cuotas, sin los anulados. Solo cuotas: tipo_movimiento = 'cobro_cuota'"
  - name: total_anulado
    expr: "COALESCE(SUM(source.importe_anulado), 0)"
    comment: "Soles de comprobantes anulados. Ya están fuera de la recaudación"
  - name: total_egresos
    expr: "COALESCE(SUM(source.importe_egreso), 0)"
    comment: "Soles que salieron de caja"
  - name: neto_caja
    expr: "COALESCE(SUM(source.importe_cobrado - source.importe_egreso), 0)"
    comment: "Recaudación menos egresos, en soles"
$$;
