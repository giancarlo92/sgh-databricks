CREATE OR REPLACE VIEW gold.admision.metricas_altas_afiliacion
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
comment: "Altas institucionales por fecha de afiliación y zona registrada."
source: gold.admision.fact_altas_afiliacion
dimensions:
  - name: fecha_alta
    expr: fecha_alta
    comment: "Día de Lima en que se registró la afiliación"
  - name: mes
    expr: "trunc(fecha_alta, 'MM')"
    comment: "Primer día del mes de la afiliación"
  - name: pais_id
    expr: pais_id
    comment: "País de residencia registrado"
  - name: departamento_id
    expr: departamento_id
    comment: "Departamento de residencia registrado"
  - name: provincia_id
    expr: provincia_id
    comment: "Provincia de residencia registrada"
  - name: distrito_id
    expr: distrito_id
    comment: "Distrito de residencia registrado"
measures:
  - name: pacientes_nuevos
    expr: "COUNT(1) FILTER (WHERE fecha_alta IS NOT NULL)"
    comment: "Afiliaciones nuevas. Total de la institución: la afiliación no tiene sede"
$$;
