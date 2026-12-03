-- Ejecutar en un SQL warehouse después de materializar Gold.
CREATE OR REPLACE VIEW gold.atenciones.metricas_flujo_atenciones
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
comment: "Atenciones y tiempos entre hitos registrados, medidos por entrada de bandeja."
source: gold.atenciones.flujo_atenciones
dimensions:
  - name: fecha_admision
    expr: source.fecha_admision
    comment: "Día de admisión del paciente. Fecha para contar atenciones"
  - name: fecha_atencion
    expr: source.fecha_atencion
    comment: "Día en que el médico registró la atención"
  - name: sede_id
    expr: source.sede_id
    comment: "Sede. Une con dim_sede.sede_id para el nombre"
  - name: especialidad_id
    expr: source.especialidad_id
    comment: "Especialidad de la atención"
  - name: especialidad
    expr: source.especialidad
    comment: "Nombre de la especialidad de la atención"
  - name: profesional_id
    expr: source.profesional_id
    comment: "Profesional que atendió. Une con dim_profesional.profesional_id para el nombre"
  - name: consultorio_id
    expr: source.consultorio_id
    comment: "Consultorio de la atención"
  - name: estado_bandeja
    expr: source.estado_bandeja
    comment: "Pendiente, Triaje realizado, Refracción o Atendido"
measures:
  - name: atenciones_activas
    expr: COUNT(1) FILTER (WHERE source.es_atencion_activa)
    comment: "Atenciones activas en la bandeja"
  - name: atenciones_completadas
    expr: COUNT(1) FILTER (WHERE source.es_completada)
    comment: "Atenciones con el encuentro médico completado"
  - name: atenciones_con_advertencia
    expr: COUNT(1) FILTER (WHERE source.es_atencion_activa AND size(source.advertencias_hitos) > 0)
    comment: "Atenciones activas con hitos faltantes o fuera de orden"
  - name: tramos_triaje_a_refraccion
    expr: COUNT(source.minutos_triaje_a_refraccion) FILTER (WHERE source.es_atencion_activa)
    comment: "Atenciones con triaje y refracción registrados en orden"
  - name: promedio_minutos_triaje_a_refraccion
    expr: AVG(source.minutos_triaje_a_refraccion) FILTER (WHERE source.es_atencion_activa)
    comment: "Minutos promedio del triaje a la refracción"
  - name: tramos_triaje_a_registro_atencion
    expr: COUNT(source.minutos_triaje_a_registro_atencion) FILTER (WHERE source.es_completada)
    comment: "Atenciones completadas con triaje antes del registro médico"
  - name: promedio_minutos_triaje_a_registro_atencion
    expr: AVG(source.minutos_triaje_a_registro_atencion) FILTER (WHERE source.es_completada)
    comment: "Minutos promedio del triaje al registro de la atención médica"
  - name: tramos_refraccion_a_registro_atencion
    expr: COUNT(source.minutos_refraccion_a_registro_atencion) FILTER (WHERE source.es_completada)
    comment: "Atenciones completadas con refracción antes del registro médico"
  - name: promedio_minutos_refraccion_a_registro_atencion
    expr: AVG(source.minutos_refraccion_a_registro_atencion) FILTER (WHERE source.es_completada)
    comment: "Minutos promedio de la refracción al registro de la atención médica"
$$;

CREATE OR REPLACE VIEW gold.atenciones.metricas_actividad_clinica
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
comment: "Actividad registrada por fecha operativa, código y ojo. La receta conserva su medicación prescrita."
source: gold.atenciones.fact_actividad_clinica
dimensions:
  - name: fecha_operativa
    expr: source.fecha_operativa
    comment: "Día de Lima del registro clínico"
  - name: sede_id
    expr: source.sede_id
    comment: "Sede. Une con dim_sede.sede_id para el nombre"
  - name: especialidad_id
    expr: source.especialidad_id
    comment: "Especialidad de la atención"
  - name: especialidad
    expr: source.especialidad
    comment: "Nombre de la especialidad de la atención"
  - name: profesional_id
    expr: source.profesional_id
    comment: "Profesional. Une con dim_profesional.profesional_id para el nombre"
  - name: tipo_actividad
    expr: source.tipo_actividad
    comment: "diagnostico, procedimiento o receta"
  - name: codigo
    expr: source.codigo
    comment: "Código CIE-10, de procedimiento o de producto. Categoría CIE-10 u oculto según el rol"
  - name: descripcion
    expr: source.descripcion
    comment: "Descripción del diagnóstico, procedimiento o medicamento"
  - name: ojo
    expr: source.ojo
    comment: "Ojo del diagnóstico o procedimiento"
  - name: producto_id
    expr: source.producto_id
    comment: "Medicamento recetado. Une con dim_producto.producto_id"
measures:
  - name: diagnosticos
    expr: COUNT(1) FILTER (WHERE source.es_atencion_activa AND source.tipo_actividad = 'diagnostico')
    comment: "Diagnósticos registrados en atenciones activas"
  - name: procedimientos
    expr: COUNT(1) FILTER (WHERE source.es_atencion_activa AND source.tipo_actividad = 'procedimiento')
    comment: "Procedimientos registrados en atenciones activas"
  - name: lineas_receta
    expr: COUNT(1) FILTER (WHERE source.es_atencion_activa AND source.tipo_actividad = 'receta')
    comment: "Líneas de receta en atenciones activas"
  - name: unidades_recetadas
    expr: SUM(source.cantidad_recetada) FILTER (WHERE source.es_atencion_activa AND source.tipo_actividad = 'receta')
    comment: "Unidades de medicamento recetadas"
$$;
