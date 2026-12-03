-- Ejecutar en un SQL warehouse después de materializar Gold.
CREATE OR REPLACE VIEW gold.agendamiento_medico.metricas_citas
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
comment: "Cohortes por la fecha programada de la cita. Atendidas requiere al menos un encuentro activo completado."
source: gold.agendamiento_medico.fact_citas
dimensions:
  - name: fecha_programada
    expr: source.fecha_programada
    comment: "Día programado de la cita"
  - name: mes_programado
    expr: "trunc(source.fecha_programada, 'MM')"
    comment: "Primer día del mes programado de la cita"
  - name: sede_id
    expr: source.sede_id
    comment: "Sede donde se atendió la cita (la de la caja que la cobró o, sin cobro, la del bloque). Une con dim_sede.sede_id para el nombre"
  - name: especialidad_id
    expr: source.especialidad_id
    comment: "Especialidad de la cita"
  - name: especialidad
    expr: source.especialidad
    comment: "Nombre de la especialidad de la cita"
  - name: profesional_id
    expr: source.profesional_id
    comment: "Profesional. Une con dim_profesional.profesional_id para el nombre"
  - name: consultorio_id
    expr: source.consultorio_id
    comment: "Consultorio de la cita"
  - name: estado_cita
    expr: source.estado_cita
    comment: "Estado actual: Reservada, Cancelada o Reprogramada. No hay estado Atendida: use la medida atendidas"
  - name: es_bloque_vigente_observado
    expr: source.es_bloque_vigente_observado
    comment: "La cita tiene una versión del bloque vigente en su fecha"
measures:
  - name: citadas
    expr: COUNT(1) FILTER (WHERE source.es_citada)
    comment: "Citas activas y citas con cancelación, ausencia o atención registrada."
  - name: atendidas
    expr: COUNT(1) FILTER (WHERE source.es_atendida)
    comment: "Citas con al menos una atención completada"
  - name: canceladas
    expr: COUNT(1) FILTER (WHERE source.es_cancelada)
    comment: "Citas canceladas"
  - name: ausentes
    expr: COUNT(1) FILTER (WHERE source.es_ausente)
    comment: "Citas con estado no-show: el paciente no se presentó. Una cita no atendida no es por eso una ausencia"
  - name: citas_reprogramadas
    expr: COUNT(1) FILTER (WHERE source.es_citada AND source.es_reprogramada)
    comment: "Citas reprogramadas al menos una vez"
  - name: reprogramaciones_registradas
    expr: SUM(source.numero_reprogramaciones) FILTER (WHERE source.es_citada)
    comment: "Total de reprogramaciones registradas"
  - name: tasa_atencion
    expr: try_divide(MEASURE(atendidas), MEASURE(citadas))
    comment: "Proporción de citas atendidas dentro del corte de fecha programada."
  - name: tasa_cancelacion
    expr: try_divide(MEASURE(canceladas), MEASURE(citadas))
    comment: "Canceladas entre citadas, como fracción de 0 a 1"
  - name: tasa_ausencia
    expr: try_divide(MEASURE(ausentes), MEASURE(citadas))
    comment: "Ausentes (no-show) entre citadas, como fracción de 0 a 1"
$$;

CREATE OR REPLACE VIEW gold.agendamiento_medico.metricas_capacidad_medica
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
comment: "Capacidad y ocupación calculadas sobre los cupos completos de los bloques activos."
source: gold.agendamiento_medico.capacidad_medica
dimensions:
  - name: fecha_programada
    expr: source.fecha_programada
    comment: "Día del cupo"
  - name: mes_programado
    expr: "trunc(source.fecha_programada, 'MM')"
    comment: "Primer día del mes del cupo"
  - name: sede_id
    expr: source.sede_id
    comment: "Sede. Une con dim_sede.sede_id para el nombre"
  - name: especialidad_id
    expr: source.especialidad_id
    comment: "Especialidad del bloque"
  - name: especialidad
    expr: source.especialidad
    comment: "Nombre de la especialidad del bloque"
  - name: profesional_id
    expr: source.profesional_id
    comment: "Profesional. Une con dim_profesional.profesional_id para el nombre"
  - name: consultorio_id
    expr: source.consultorio_id
    comment: "Consultorio del bloque"
  - name: turno_id
    expr: source.turno_id
    comment: "Turno del bloque"
measures:
  - name: cupos
    expr: COUNT(1)
    comment: "Cupos completos ofrecidos en los bloques activos"
  - name: cupos_ocupados
    expr: COUNT(1) FILTER (WHERE source.es_ocupado)
    comment: "Cupos con al menos una cita activa"
  - name: cupos_libres
    expr: COUNT(1) FILTER (WHERE NOT source.es_ocupado)
    comment: "Cupos sin citas activas"
  - name: cupos_sobreocupados
    expr: COUNT(1) FILTER (WHERE source.es_sobreocupado)
    comment: "Cupos con más de una cita activa"
  - name: tasa_ocupacion
    expr: try_divide(MEASURE(cupos_ocupados), MEASURE(cupos))
    comment: "Cupos ocupados entre cupos, como fracción de 0 a 1. Por 100 es el porcentaje"
$$;
