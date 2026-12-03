CREATE OR REPLACE VIEW gold.centro_quirurgico.metricas_programacion_quirurgica
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
comment: "Cohorte de programaciones por fecha de cita. Una programación realizada puede tener varios partes."
source: gold.centro_quirurgico.cirugias_programadas
dimensions:
  - name: fecha_programada
    expr: fecha_programada
    comment: "Día de la cita de la cirugía"
  - name: sede_id
    expr: sede_id
    comment: "Sede. Une con dim_sede.sede_id para el nombre"
  - name: cirujano_id
    expr: cirujano_id
    comment: "Cirujano. Une con dim_profesional.profesional_id para el nombre"
  - name: estado_programacion_id
    expr: estado_programacion_id
    comment: "Estado de la programación en SGH"
measures:
  - name: programadas
    expr: "COUNT(1) FILTER (WHERE activo AND fecha_programada IS NOT NULL)"
    comment: "Cirugías programadas activas. No son cirugías realizadas"
  - name: programadas_con_parte
    expr: "COUNT(1) FILTER (WHERE activo AND fecha_programada IS NOT NULL AND tiene_parte_realizado)"
    comment: "Programaciones que ya tienen un parte quirúrgico"
  - name: tasa_realizacion
    expr: "try_divide(MEASURE(programadas_con_parte), MEASURE(programadas))"
    comment: "Programaciones con parte entre programadas, como fracción de 0 a 1"
$$;

CREATE OR REPLACE VIEW gold.centro_quirurgico.metricas_partes_quirurgicos
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
comment: "Cirugías realizadas (partes quirúrgicos) por fecha del parte."
source: gold.centro_quirurgico.cirugias_realizadas
dimensions:
  - name: fecha_realizada
    expr: fecha_realizada
    comment: "Día en que se operó según el parte"
  - name: sede_id
    expr: sede_id
    comment: "Sede. Une con dim_sede.sede_id para el nombre"
  - name: cirujano_id
    expr: cirujano_id
    comment: "Cirujano. Une con dim_profesional.profesional_id para el nombre"
measures:
  - name: partes_realizados
    expr: "COUNT(1) FILTER (WHERE activo)"
    comment: "Cirugías realizadas: partes quirúrgicos activos"
  - name: programaciones_realizadas
    expr: "COUNT(DISTINCT programacion_id) FILTER (WHERE activo)"
    comment: "Programaciones distintas que se operaron"
  - name: duracion_promedio_minutos
    expr: "AVG(duracion_minutos) FILTER (WHERE activo)"
    comment: "Minutos promedio de la cirugía"
$$;
