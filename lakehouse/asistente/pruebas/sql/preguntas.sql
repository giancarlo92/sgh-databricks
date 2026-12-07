-- Las preguntas del manual con las frases que deben aparecer en los textos encontrados.
SELECT id, pregunta, to_json(debe_aparecer) AS debe_aparecer FROM silver.asistente.preguntas_manual ORDER BY id;
