-- Los valores reales que reemplazan a {PRECIO:código}, {STOCK:código:sede} y {FECHA_CORTE} en las respuestas esperadas.
SELECT concat('{PRECIO:', codigo, '}') AS marca, concat('S/ ', format_number(precio, 2)) AS valor FROM gold.asistente.precios WHERE precio IS NOT NULL
UNION ALL
SELECT concat('{STOCK:', e.codigo, ':', s.sede, '}'), array_join(array_sort(collect_list(concat(e.almacen, ' ', e.disponibles))), ', ')
FROM gold.asistente.existencias AS e JOIN VALUES ('Sede Norte'), ('Sede Sur') AS s(sede) ON contains(e.almacen, upper(s.sede)) GROUP BY ALL
UNION ALL
SELECT '{FECHA_CORTE}', CAST(max(fecha_corte) AS STRING) FROM gold.asistente.existencias;
