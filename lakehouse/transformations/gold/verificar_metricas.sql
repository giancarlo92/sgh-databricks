-- Prueba de las 14 vistas métricas de Gold: consulta todas sus medidas (64).
-- La tarea falla si alguna vista o medida no se puede calcular. Si una vista suma una medida, agrégala aquí.

-- gold.admision.metricas_altas_afiliacion · medidas: 1
SELECT MEASURE(pacientes_nuevos) AS pacientes_nuevos
FROM gold.admision.metricas_altas_afiliacion;

-- gold.agendamiento_medico.metricas_capacidad_medica · medidas: 5
SELECT MEASURE(cupos) AS cupos,
       MEASURE(cupos_ocupados) AS cupos_ocupados,
       MEASURE(cupos_libres) AS cupos_libres,
       MEASURE(cupos_sobreocupados) AS cupos_sobreocupados,
       MEASURE(tasa_ocupacion) AS tasa_ocupacion
FROM gold.agendamiento_medico.metricas_capacidad_medica;

-- gold.agendamiento_medico.metricas_citas · medidas: 9
SELECT MEASURE(citadas) AS citadas,
       MEASURE(atendidas) AS atendidas,
       MEASURE(canceladas) AS canceladas,
       MEASURE(ausentes) AS ausentes,
       MEASURE(citas_reprogramadas) AS citas_reprogramadas,
       MEASURE(reprogramaciones_registradas) AS reprogramaciones_registradas,
       MEASURE(tasa_atencion) AS tasa_atencion,
       MEASURE(tasa_cancelacion) AS tasa_cancelacion,
       MEASURE(tasa_ausencia) AS tasa_ausencia
FROM gold.agendamiento_medico.metricas_citas;

-- gold.atenciones.metricas_actividad_clinica · medidas: 4
SELECT MEASURE(diagnosticos) AS diagnosticos,
       MEASURE(procedimientos) AS procedimientos,
       MEASURE(lineas_receta) AS lineas_receta,
       MEASURE(unidades_recetadas) AS unidades_recetadas
FROM gold.atenciones.metricas_actividad_clinica;

-- gold.atenciones.metricas_flujo_atenciones · medidas: 9
SELECT MEASURE(atenciones_activas) AS atenciones_activas,
       MEASURE(atenciones_completadas) AS atenciones_completadas,
       MEASURE(atenciones_con_advertencia) AS atenciones_con_advertencia,
       MEASURE(tramos_triaje_a_refraccion) AS tramos_triaje_a_refraccion,
       MEASURE(promedio_minutos_triaje_a_refraccion) AS promedio_minutos_triaje_a_refraccion,
       MEASURE(tramos_triaje_a_registro_atencion) AS tramos_triaje_a_registro_atencion,
       MEASURE(promedio_minutos_triaje_a_registro_atencion) AS promedio_minutos_triaje_a_registro_atencion,
       MEASURE(tramos_refraccion_a_registro_atencion) AS tramos_refraccion_a_registro_atencion,
       MEASURE(promedio_minutos_refraccion_a_registro_atencion) AS promedio_minutos_refraccion_a_registro_atencion
FROM gold.atenciones.metricas_flujo_atenciones;

-- gold.centro_quirurgico.metricas_partes_quirurgicos · medidas: 3
SELECT MEASURE(partes_realizados) AS partes_realizados,
       MEASURE(programaciones_realizadas) AS programaciones_realizadas,
       MEASURE(duracion_promedio_minutos) AS duracion_promedio_minutos
FROM gold.centro_quirurgico.metricas_partes_quirurgicos;

-- gold.centro_quirurgico.metricas_programacion_quirurgica · medidas: 3
SELECT MEASURE(programadas) AS programadas,
       MEASURE(programadas_con_parte) AS programadas_con_parte,
       MEASURE(tasa_realizacion) AS tasa_realizacion
FROM gold.centro_quirurgico.metricas_programacion_quirurgica;

-- gold.economia.metricas_caja · medidas: 8
SELECT MEASURE(comprobantes_cobrados) AS comprobantes_cobrados,
       MEASURE(cuotas_cobradas) AS cuotas_cobradas,
       MEASURE(comprobantes_anulados) AS comprobantes_anulados,
       MEASURE(egresos) AS egresos,
       MEASURE(recaudacion) AS recaudacion,
       MEASURE(total_anulado) AS total_anulado,
       MEASURE(total_egresos) AS total_egresos,
       MEASURE(neto_caja) AS neto_caja
FROM gold.economia.metricas_caja;

-- gold.eventos.metricas_recorrido_citas · medidas: 7
SELECT MEASURE(citas) AS citas,
       MEASURE(llegadas) AS llegadas,
       MEASURE(atendidas) AS atendidas,
       MEASURE(ausencias) AS ausencias,
       MEASURE(tasa_de_llegada) AS tasa_de_llegada,
       MEASURE(minutos_llegada_a_consulta_promedio) AS minutos_llegada_a_consulta_promedio,
       MEASURE(coincidencia_con_sgh) AS coincidencia_con_sgh
FROM gold.eventos.metricas_recorrido_citas;

-- gold.farmacia.kpi_contratos_montura · medidas: 4
SELECT MEASURE(contratos_por_conciliar) AS contratos_por_conciliar,
       MEASURE(total_generado) AS total_generado,
       MEASURE(total_pagado) AS total_pagado,
       MEASURE(saldo_resumen) AS saldo_resumen
FROM gold.farmacia.kpi_contratos_montura;

-- gold.farmacia.kpi_lineas_venta · medidas: 2
SELECT MEASURE(unidades_dispensadas) AS unidades_dispensadas,
       MEASURE(importe_lineas) AS importe_lineas
FROM gold.farmacia.kpi_lineas_venta;

-- gold.farmacia.kpi_stock_medicamentos · medidas: 4
SELECT MEASURE(unidades_existentes) AS unidades_existentes,
       MEASURE(existencias_bajo_minimo) AS existencias_bajo_minimo,
       MEASURE(lotes_con_existencia) AS lotes_con_existencia,
       MEASURE(unidades_por_lote) AS unidades_por_lote
FROM gold.farmacia.kpi_stock_medicamentos;

-- gold.farmacia.kpi_ventas_farmacia · medidas: 3
SELECT MEASURE(ventas) AS ventas,
       MEASURE(importe_ventas) AS importe_ventas,
       MEASURE(ticket_medio) AS ticket_medio
FROM gold.farmacia.kpi_ventas_farmacia;

-- gold.personal.metricas_cobertura_especialidad · medidas: 2
SELECT MEASURE(profesionales_activos) AS profesionales_activos,
       MEASURE(asignaciones_activas) AS asignaciones_activas
FROM gold.personal.metricas_cobertura_especialidad;
