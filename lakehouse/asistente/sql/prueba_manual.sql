-- Prueba del buscador del manual: ¿los primeros trozos traen todo lo que hace falta para responder?
-- Preguntas: manual/preguntas.jsonl del volumen (id, modulo, pregunta, debe_aparecer).
--   debe_aparecer es una lista de requisitos, y cada requisito es una lista de frases que valen. Se cumple si aparece
--   al menos una frase de cada requisito. Las frases llevan los mismos reemplazos que el manual.

CREATE OR REPLACE TABLE silver.asistente.preguntas_manual
COMMENT 'Preguntas para probar el buscador del manual'
AS
WITH cambios AS (
  SELECT array_sort(collect_list(struct(orden, patron, reemplazo))) AS lista FROM silver.asistente.reemplazos
)
SELECT id, modulo, pregunta,
  transform(debe_aparecer, requisito -> transform(requisito, frase ->
    lower(aggregate(lista, frase, (t, r) -> regexp_replace(t, r.patron, r.reemplazo))))) AS debe_aparecer
FROM read_files('/Volumes/bronze/asistente/documentos/manual/preguntas.jsonl', format => 'json',
  schema => 'id STRING, modulo STRING, pregunta STRING, debe_aparecer ARRAY<ARRAY<STRING>>')
CROSS JOIN cambios;

-- Los 5 trozos que trae el buscador para cada pregunta, del mejor al peor.
CREATE OR REPLACE TABLE silver.asistente.prueba_manual
COMMENT 'Última prueba del buscador del manual: los trozos que trajo para cada pregunta'
AS
SELECT p.id AS pregunta_id, b.id AS toma_id, b.texto_responder, b.search_score AS puntaje,
  row_number() OVER (PARTITION BY p.id ORDER BY b.search_score DESC) AS puesto
FROM silver.asistente.preguntas_manual AS p,
  LATERAL (SELECT * FROM vector_search(index => 'gold.asistente.manual_indice', query_text => p.pregunta, num_results => 5)) AS b;

-- Resultado: cuántas preguntas quedan completas con 1, 3 y 5 trozos, y cuáles fallan.
WITH textos AS (
  SELECT p.id, p.modulo, p.pregunta, p.debe_aparecer, n.trozos,
    coalesce(lower(string_agg(r.texto_responder, ' ')), '') AS texto
  FROM silver.asistente.preguntas_manual AS p
  CROSS JOIN (SELECT explode(array(1, 3, 5)) AS trozos) AS n
  LEFT JOIN silver.asistente.prueba_manual AS r ON r.pregunta_id = p.id AND r.puesto <= n.trozos
  GROUP BY p.id, p.modulo, p.pregunta, p.debe_aparecer, n.trozos
),
notas AS (
  SELECT *, forall(debe_aparecer, requisito -> exists(requisito, frase -> contains(texto, frase))) AS completa FROM textos
)
SELECT trozos, count(*) AS preguntas, count_if(completa) AS aciertos,
  array_sort(collect_list(CASE WHEN NOT completa THEN concat(id, ' ', pregunta) END)) AS fallan
FROM notas
GROUP BY trozos
ORDER BY trozos;
