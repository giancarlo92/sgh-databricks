CREATE OR REPLACE VIEW gold.eventos.metricas_recorrido_citas
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
comment: "Recorrido de las citas que llegaron por eventos, cruzado con SGH."
source: gold.eventos.recorrido_citas
dimensions:
  - name: fecha_cita
    expr: fecha_cita
    comment: "Día programado de la cita en SGH"
  - name: sede
    expr: sede
    comment: "Nombre de la sede"
  - name: resultado
    expr: resultado
    comment: "Atendida, Cancelada, No asistió, Llegó sin consulta o Reservada"
measures:
  - name: citas
    expr: "COUNT(1)"
    comment: "Citas que llegaron por eventos (simuladas)"
  - name: llegadas
    expr: "COUNT(1) FILTER (WHERE llegada_at IS NOT NULL)"
    comment: "Citas con llegada del paciente"
  - name: atendidas
    expr: "COUNT(1) FILTER (WHERE resultado = 'Atendida')"
    comment: "Citas con consulta completada"
  - name: ausencias
    expr: "COUNT(1) FILTER (WHERE resultado = 'No asistió')"
    comment: "Citas en que el paciente no asistió"
  - name: tasa_de_llegada
    expr: "try_divide(MEASURE(llegadas), MEASURE(citas))"
    comment: "Llegadas entre citas, como fracción de 0 a 1"
  - name: minutos_llegada_a_consulta_promedio
    expr: AVG(minutos_llegada_a_consulta)
    comment: "Minutos promedio de la llegada a la consulta"
  - name: coincidencia_con_sgh
    expr: "try_divide(COUNT(1) FILTER (WHERE coincide_con_sgh), COUNT(1))"
    comment: "Fracción de citas cuyo resultado coincide con la regla de asistencia de Gold (asistencia_citas)"
$$;
