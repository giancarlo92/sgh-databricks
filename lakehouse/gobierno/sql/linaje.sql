-- SGH · Linaje de una tabla de Gold
-- Consulta de solo lectura. Recorre system.access.table_lineage desde una tabla hacia atrás: Gold, Silver,
-- Bronze y los archivos del volumen de ingesta. No forma parte del job SGH - Seguridad.
--
-- Parámetro :tabla, el nombre completo de la tabla, por ejemplo gold.agendamiento_medico.fact_citas.
-- Cada fila es un tramo: la tabla destino lee de origen.
--   nivel        1 = fuentes directas de :tabla, 2 = fuentes de esas fuentes, y así hasta 10
--   tipo_origen  TABLE, STREAMING_TABLE, MATERIALIZED_VIEW, VIEW o PATH (archivos de un volumen)
--   escrito_por  job o pipeline que escribió el destino la última vez que se registró ese tramo
--   origen vacío Unity Catalog registró que se escribió el destino, pero no de dónde leyó
-- Cómo leer el resultado y por qué faltan tramos: lakehouse/gobierno/README.md, sección Linaje.

WITH RECURSIVE
nombres AS (
  -- Nombre actual de cada job y pipeline. Las tablas de sistema guardan una fila por cambio.
  SELECT 'JOB' AS entity_type, job_id AS entity_id, max_by(name, change_time) AS nombre
  FROM system.lakeflow.jobs
  GROUP BY job_id
  UNION ALL
  SELECT 'PIPELINE', pipeline_id, max_by(name, change_time)
  FROM system.lakeflow.pipelines
  GROUP BY pipeline_id
),
escrituras AS (
  -- Solo eventos que escriben una tabla. Los archivos de un volumen se agrupan por carpeta: un lote por archivo.
  SELECT
    linaje.target_table_full_name AS destino,
    COALESCE(linaje.source_table_full_name, regexp_replace(linaje.source_path, '[^/]+/?$', '')) AS origen,
    linaje.source_type AS tipo_origen,
    COALESCE(nombre.nombre, concat(lower(linaje.entity_type), ' ', linaje.entity_id)) AS escrito_por,
    linaje.event_time
  FROM system.access.table_lineage AS linaje
  LEFT JOIN nombres AS nombre
    ON nombre.entity_type = linaje.entity_type AND nombre.entity_id = linaje.entity_id
  WHERE linaje.target_table_full_name IS NOT NULL
),
tramos AS (
  SELECT destino, origen,
    max_by(tipo_origen, event_time) AS tipo_origen,
    max_by(escrito_por, event_time) AS escrito_por,
    max(event_time) AS ultimo_evento
  FROM escrituras
  WHERE origen IS NOT NULL AND origen <> destino
  GROUP BY destino, origen
  UNION ALL
  -- Tablas que se escribieron sin ningún origen registrado: el recorrido se corta ahí.
  SELECT destino, NULL, NULL, max_by(escrito_por, event_time), max(event_time)
  FROM escrituras
  GROUP BY destino
  HAVING count(origen) = 0
),
recorrido (nivel, destino, origen, tipo_origen, escrito_por, ultimo_evento) AS (
  SELECT 1, destino, origen, tipo_origen, escrito_por, ultimo_evento
  FROM tramos
  WHERE destino = :tabla
  UNION ALL
  SELECT anterior.nivel + 1, tramo.destino, tramo.origen, tramo.tipo_origen, tramo.escrito_por, tramo.ultimo_evento
  FROM recorrido AS anterior
  INNER JOIN tramos AS tramo ON tramo.destino = anterior.origen
  WHERE anterior.nivel < 10
)
SELECT
  min(nivel) AS nivel,
  split_part(destino, '.', 1) AS capa_destino,
  destino,
  CASE
    WHEN origen IS NULL THEN 'sin registro'
    WHEN tipo_origen = 'PATH' THEN 'volumen'
    ELSE split_part(origen, '.', 1)
  END AS capa_origen,
  origen,
  tipo_origen,
  escrito_por,
  ultimo_evento
FROM recorrido
GROUP BY destino, origen, tipo_origen, escrito_por, ultimo_evento
ORDER BY nivel, destino, origen;
