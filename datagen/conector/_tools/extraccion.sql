-- Piezas SQL que usa _tools/generar_extraccion.py. Cada pieza empieza con «-- @plantilla <nombre>» y
-- termina donde empieza la siguiente; {{marcador}} se reemplaza por el valor que pasa el generador.

-- @plantilla encabezado
BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'UTC';
SET LOCAL statement_timeout = '15s';
SELECT json_build_object('snapshot_at', to_char(transaction_timestamp(), 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));
-- @plantilla tabla
SELECT json_build_object('table', '{{tabla}}', 'row', row_to_json(source))
FROM (
  SELECT
    {{columnas}}
  FROM sgh."{{tabla}}"
  ORDER BY {{orden}}
) AS source;
-- @plantilla cierre
COMMIT;
-- @plantilla columna_origen
"{{columna}}"
-- @plantilla columna_origen_texto
"{{columna}}"::text AS "{{columna}}"
-- @plantilla lector_bronze
-- SGH {{titulo}} · {{tabla}}
-- Generado por datagen/conector/_tools/generar_extraccion.py con todas las columnas del origen.
SELECT
{{seleccion}},
  CAST(:batch_path AS STRING) AS _source_file,
  current_timestamp() AS _ingested_at,
  _rescued_data
FROM read_files(
  :batch_path,
  format => 'json',
  pathGlobFilter => '*.jsonl',
  schema => '{{esquema}}',
  rescuedDataColumn => '_rescued_data'
);
-- @plantilla columna_lector
  `{{columna}}`
-- @plantilla columna_esquema
`{{columna}}` STRING
-- @plantilla columna_rescatada
`_rescued_data` STRING
