-- El alta se registra para toda la institución.
SELECT trunc(fecha_alta, 'MM') AS mes, COUNT(*) AS pacientes_nuevos
FROM gold.admision.fact_altas_afiliacion
WHERE fecha_alta BETWEEN :desde AND :hasta
GROUP BY trunc(fecha_alta, 'MM')
ORDER BY mes;
