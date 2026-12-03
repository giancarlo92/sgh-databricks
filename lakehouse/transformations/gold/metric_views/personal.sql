CREATE OR REPLACE VIEW gold.personal.metricas_cobertura_especialidad
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
comment: "Profesionales activos asignados a cada especialidad."
source: gold.personal.asignacion_especialidad
dimensions:
  - name: especialidad_id
    expr: especialidad_id
    comment: "Especialidad"
  - name: especialidad
    expr: especialidad
    comment: "Nombre de la especialidad"
measures:
  - name: profesionales_activos
    expr: "COUNT(DISTINCT profesional_id) FILTER (WHERE activo AND profesional_activo AND especialidad_activa)"
    comment: "Profesionales activos asignados a la especialidad"
  - name: asignaciones_activas
    expr: "COUNT(1) FILTER (WHERE activo AND profesional_activo AND especialidad_activa)"
    comment: "Asignaciones activas profesional y especialidad"
$$;
