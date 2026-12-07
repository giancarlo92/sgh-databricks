-- La primera regla que se cumple para este texto, si hay alguna.
SELECT accion, mensaje, fuente FROM gold.asistente.reglas
WHERE para IN ('todos', 'asistente') AND momento = :momento AND lower(:texto) RLIKE patron
ORDER BY orden LIMIT 1;
