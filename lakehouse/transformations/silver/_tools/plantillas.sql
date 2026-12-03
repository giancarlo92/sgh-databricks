-- Piezas SQL que usa _tools/generate.py. Cada pieza empieza en su línea de plantilla y llega hasta la
-- siguiente; generate.py cambia cada marcador doble entre llaves por su valor. El salto de la última
-- línea no forma parte de la pieza: una línea vacía al final indica que la pieza termina en salto de línea.
-- @plantilla cabecera
-- Generado desde {{origen}} por lakehouse/transformations/silver/_tools/generate.py.

-- @plantilla separador_comando

-- COMMAND ----------

-- @plantilla identificador
`{{campo}}`
-- @plantilla literal
'{{valor}}'
-- @plantilla vacio
CAST(array() AS ARRAY<STRING>)
-- @plantilla motivo
CASE WHEN {{condicion}} THEN '{{etiqueta}}' END
-- @plantilla motivos
filter(array(
    {{clausulas}}
  ), motivo -> motivo IS NOT NULL)
-- @plantilla inventario
array_sort(map_keys(tables)) = array({{nombres}})
-- @plantilla inventario_legado
array_sort(map_keys(tables)) IN (array({{nombres}}), array({{legado}}))
-- @plantilla lotes
CREATE TEMPORARY VIEW {{prefijo}}_lotes_silver AS
WITH confirmaciones AS (
  SELECT run_id AS ingest_run_id, TRY_CAST(snapshot_at AS TIMESTAMP) AS snapshot_at
  FROM read_files(
    '${sgh.silver.control_path}/commits', format => 'json', pathGlobFilter => '*.json',
    schema => 'run_id STRING, snapshot_at STRING'
  )
  WHERE run_id RLIKE '^[0-9]+$' AND _metadata.file_name = concat(run_id, '.json')
), recibos AS (
  SELECT run_id AS ingest_run_id, TRY_CAST(snapshot_at AS TIMESTAMP) AS snapshot_at,
    base_run_id, tables
  FROM read_files(
    '${sgh.silver.control_path}/results', format => 'json', pathGlobFilter => '*.json',
    schema => 'run_id STRING, bundle STRING, status STRING, snapshot_at STRING, base_run_id STRING, tables MAP<STRING, STRUCT<rows: BIGINT>>'
  )
  WHERE bundle = '{{recibo}}' AND status = 'succeeded'
    AND _metadata.file_name = concat(run_id, '.json')
    AND {{inventario}}
    AND forall(map_values(tables), resultado -> resultado.rows IS NOT NULL AND resultado.rows >= 0)
), secuencia AS (
  SELECT c.ingest_run_id, c.snapshot_at, r.tables, r.base_run_id,
    LAG(c.ingest_run_id) OVER (ORDER BY c.snapshot_at, c.ingest_run_id) AS lote_anterior
  FROM confirmaciones AS c
  INNER JOIN recibos AS r USING (ingest_run_id, snapshot_at)
), integridad AS (
  SELECT ingest_run_id, snapshot_at, tables,
    COUNT_IF(NOT (base_run_id <=> lote_anterior)) OVER (
      ORDER BY snapshot_at, ingest_run_id ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS saltos
  FROM secuencia
)
SELECT ingest_run_id, snapshot_at, tables
FROM integridad
WHERE saltos = 0;

-- @plantilla texto_opcional
NULLIF(TRIM(bronce.`{{campo}}`), '')
-- @plantilla texto
TRIM(bronce.`{{campo}}`)
-- @plantilla conversion
TRY_CAST(NULLIF(TRIM(bronce.`{{campo}}`), '') AS {{tipo}})
-- @plantilla columna_tipada
{{expresion}} AS `{{campo}}`
-- @plantilla columna_bronce
bronce.`{{campo}}`
-- @plantilla columna_dato
dato.`{{campo}}`
-- @plantilla columna_evento
evento.`{{campo}}`
-- @plantilla patron
`{{campo}}` IS NOT NULL AND NOT (`{{campo}}` RLIKE '{{patron}}')
-- @plantilla patron_minusculas
`{{campo}}` IS NOT NULL AND NOT (lower(`{{campo}}`) RLIKE '{{patron}}')
-- @plantilla conversion_fallida
NULLIF(TRIM(_original.`{{campo}}`), '') IS NOT NULL AND `{{campo}}` IS NULL
-- @plantilla decimales_de_mas
({{faltante}}) OR length(regexp_extract(TRIM(_original.`{{campo}}`), '[.]([0-9]*[1-9])0*$', 1)) > {{escala}}
-- @plantilla nulo
`{{campo}}` IS NULL
-- @plantilla nulo_o_vacio
`{{campo}}` IS NULL OR `{{campo}}` = ''
-- @plantilla datos_rescatados
_rescued_data IS NOT NULL
-- @plantilla clave_duplicada_en_lote
_duplicados > 1
-- @plantilla operacion_invalida
NOT COALESCE(change_type IN ('UPSERT', 'DELETE'), false)
-- @plantilla regla_incumplida
NOT COALESCE(({{regla}}), false)
-- @plantilla solo_upsert
CASE WHEN change_type = 'UPSERT' THEN {{motivos}} ELSE CAST(array() AS ARRAY<STRING>) END
-- @plantilla linea_original
    struct({{columnas}}) AS _original,

-- @plantilla excluir_original
, _original
-- @plantilla columna_operacion
, change_type
-- @plantilla calidad
CREATE TEMPORARY VIEW {{calidad}} AS
WITH tipada AS (
  SELECT
    {{campos}},
{{linea_original}}    ingest_run_id, _source_file, _rescued_data{{operacion}}
  FROM bronze.{{modulo}}.{{tabla}} AS bronce
), claves AS (
  SELECT *,
    COUNT(*) OVER (PARTITION BY ingest_run_id, {{claves}}) AS _duplicados
  FROM tipada
)
SELECT * EXCEPT (_rescued_data{{excluir_original}}, _duplicados),
  concat({{motivos_fijos}}, {{motivos_tipados}}) AS motivos,
  {{advertencias}} AS advertencias
FROM claves;

-- COMMAND ----------

CREATE TEMPORARY VIEW {{fotos}} AS
WITH observadas AS (
  SELECT ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM {{calidad}}
  GROUP BY ingest_run_id
)
SELECT lote.ingest_run_id, lote.snapshot_at,
  lote.tables['{{tabla}}'].rows AS filas_esperadas,
  COALESCE(observada.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observada.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observada.filas_recibidas, 0) = lote.tables['{{tabla}}'].rows AS completo
FROM {{prefijo}}_lotes_silver AS lote
LEFT JOIN observadas AS observada USING (ingest_run_id);

-- @plantilla foto_vigente
CREATE OR REPLACE TABLE silver.{{modulo}}.{{tabla}}
USING DELTA
COMMENT '{{tabla}} con su última foto completa y válida en Silver ({{detalle}})'
AS
WITH foto AS (
  SELECT ingest_run_id, snapshot_at
  FROM {{fotos}}
  WHERE completo AND filas_rechazadas = 0
  ORDER BY snapshot_at DESC, ingest_run_id DESC
  LIMIT 1
)
SELECT {{columnas}}, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
FROM {{calidad}} AS dato
INNER JOIN foto ON dato.ingest_run_id = foto.ingest_run_id;

-- @plantilla historial_scd2
CREATE OR REFRESH STREAMING TABLE {{tabla}}
COMMENT '{{tabla}} con historial SCD 2 desde fotos confirmadas'
TBLPROPERTIES ('pipelines.reset.allowed' = 'false');

CREATE FLOW aplicar_{{tabla}} AS AUTO CDC INTO {{tabla}}
FROM SNAPSHOT (
  SELECT {{columnas}}, dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.advertencias
  FROM {{calidad}} AS dato
  INNER JOIN {{fotos}} AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE foto.completo AND foto.filas_rechazadas = 0
    AND foto.ingest_run_id = (SELECT version.ingest_run_id FROM current_snapshot_version())
)
WITH VERSION (
  SELECT struct(snapshot_at, ingest_run_id) AS version
  FROM {{fotos}}
  WHERE completo AND filas_rechazadas = 0
    AND (
      NOT EXISTS (SELECT 1 FROM last_snapshot_version())
      OR struct(snapshot_at, ingest_run_id) > (SELECT version FROM last_snapshot_version())
    )
  ORDER BY snapshot_at, ingest_run_id
  LIMIT 1
)
KEYS ({{claves}})
STORED AS SCD TYPE 2
TRACK HISTORY ON {{seguidas}};

-- @plantilla eventos
CREATE OR REPLACE TABLE silver.{{modulo}}.{{tabla}}
USING DELTA
COMMENT 'Eventos de SGH por event_id con procedencia de simulación'
AS
WITH ultimos AS (
  SELECT dato.*, foto.snapshot_at
  FROM {{calidad}} AS dato
  INNER JOIN {{fotos}} AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE foto.completo AND size(dato.motivos) = 0
  QUALIFY ROW_NUMBER() OVER (PARTITION BY {{claves}} ORDER BY foto.snapshot_at DESC, foto.ingest_run_id DESC) = 1
)
SELECT {{columnas}}, evento.ingest_run_id, evento.snapshot_at, evento._source_file, evento.advertencias
FROM ultimos AS evento
WHERE evento.change_type = 'UPSERT';

-- @plantilla cambios_cdc
CREATE OR REFRESH PRIVATE STREAMING TABLE {{cambios}} (
  CONSTRAINT lote_visible EXPECT (lote_visible) ON VIOLATION FAIL UPDATE,
  CONSTRAINT fila_valida EXPECT (size(motivos) = 0),
  CONSTRAINT plausibilidad EXPECT (size(advertencias) = 0)
)
TBLPROPERTIES ('pipelines.reset.allowed' = 'false')
AS
WITH marcadores AS (
  SELECT run_id AS ingest_run_id, TRY_CAST(snapshot_at AS TIMESTAMP) AS snapshot_at,
    _metadata.file_name AS archivo
  FROM STREAM read_files(
    '${sgh.silver.control_path}/commits', format => 'json', pathGlobFilter => '*.json',
    schema => 'run_id STRING, snapshot_at STRING'
  )
)
SELECT {{columnas}}, lote.ingest_run_id, lote.snapshot_at, dato._source_file, dato.change_type,
  COALESCE(dato.motivos, CAST(array() AS ARRAY<STRING>)) AS motivos,
  COALESCE(dato.advertencias, CAST(array() AS ARRAY<STRING>)) AS advertencias,
  COALESCE(foto.completo AND lote.archivo = concat(lote.ingest_run_id, '.json'), false) AS lote_visible,
  dato.ingest_run_id IS NOT NULL AS tiene_fila
FROM marcadores AS lote
LEFT JOIN {{fotos}} AS foto ON lote.ingest_run_id = foto.ingest_run_id AND lote.snapshot_at = foto.snapshot_at
LEFT JOIN {{calidad}} AS dato ON lote.ingest_run_id = dato.ingest_run_id;

CREATE TEMPORARY VIEW {{cambios}}_validos AS
SELECT * EXCEPT (motivos, lote_visible, tiene_fila)
FROM STREAM({{cambios}})
WHERE lote_visible AND tiene_fila AND size(motivos) = 0;

CREATE OR REFRESH STREAMING TABLE {{tabla}}
COMMENT '{{tabla}} tipada desde cambios confirmados de Bronce'
TBLPROPERTIES ('pipelines.reset.allowed' = 'false');

CREATE FLOW aplicar_{{tabla}} AS AUTO CDC INTO {{tabla}}
FROM STREAM({{cambios}}_validos)
KEYS ({{claves}})
APPLY AS DELETE WHEN change_type = 'DELETE'
SEQUENCE BY STRUCT(snapshot_at, ingest_run_id)
COLUMNS * EXCEPT (change_type)
STORED AS SCD TYPE {{scd}}{{seguimiento}};

-- @plantilla seguimiento

TRACK HISTORY ON {{columnas}}
-- @plantilla hmac_valido
dato.`{{campo}}` RLIKE '{{patron}}'
-- @plantilla ambas
{{izquierda}} AND {{derecha}}
-- @plantilla clave_json
to_json(struct({{columnas}}))
-- @plantilla clave_si
CASE WHEN {{condicion}} THEN {{clave}} END
-- @plantilla rechazos_fila
  SELECT '{{tabla}}' AS tabla, {{clave}} AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM {{calidad}} AS dato
  INNER JOIN {{fotos}} AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
-- @plantilla rechazos_lote
  SELECT '{{tabla}}', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM {{fotos}}
  WHERE NOT completo
-- @plantilla union

  UNION ALL

-- @plantilla cuarentena
INSERT INTO silver.configuracion.cuarentena BY NAME
REPLACE WHERE modulo = '{{modulo}}' AND tabla IN ({{tablas}})
WITH rechazos AS (
{{rechazos}}
), agrupados AS (
  SELECT tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas,
    COUNT(*) AS ocurrencias
  FROM rechazos
  GROUP BY tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas
)
SELECT sha2(to_json(struct(tabla, clave, ingest_run_id, _source_file, motivos, filas_esperadas, filas_recibidas)), 256) AS id_rechazo,
  tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas, ocurrencias,
  '{{modulo}}' AS modulo
FROM agrupados;

-- @plantilla tabla_delta
CREATE OR REPLACE TABLE {{tabla}}
-- @plantilla afiliaciones_calidad
CREATE TEMPORARY VIEW admision_afiliaciones_calidad AS
{{consulta}};

-- @plantilla inicio_consulta

AS

-- @plantilla fin_sentencia
;

-- @plantilla lectura_continua
FROM STREAM read_files(
-- @plantilla lectura_lote
FROM read_files(
