-- Manual de uso para el asistente: de los archivos del volumen a los trozos que lee el buscador.
--   Bronze: cada archivo tal como llegó. Silver: un paso por fila, con los ejemplos cambiados por palabras generales.
--   Gold: un trozo por toma, con el margen de las tomas vecinas del mismo módulo.
-- Volumen bronze.asistente.documentos: manual/<versión de la web>/*.md y manual/reemplazos.jsonl (orden, patron, reemplazo).

CREATE SCHEMA IF NOT EXISTS bronze.asistente COMMENT 'Textos del asistente, tal como llegaron';
CREATE SCHEMA IF NOT EXISTS silver.asistente COMMENT 'Textos del asistente, limpios y por pasos';
CREATE SCHEMA IF NOT EXISTS gold.asistente   COMMENT 'Textos que el asistente busca y muestra';
CREATE VOLUME IF NOT EXISTS bronze.asistente.documentos COMMENT 'Archivos del asistente';

-- ============================================================================================================
-- Bronze: cada versión distinta de un archivo se guarda una sola vez
-- ============================================================================================================

CREATE TABLE IF NOT EXISTS bronze.asistente.manual (
  archivo      STRING COMMENT 'Ruta del archivo en el volumen',
  version_web  STRING COMMENT 'Versión de la web que describe: la carpeta del archivo',
  contenido    STRING COMMENT 'Texto completo, sin cambios',
  huella       STRING COMMENT 'SHA-256 del texto',
  _ingested_at TIMESTAMP COMMENT 'Cuándo se leyó'
)
COMMENT 'Guías del manual de la web, una fila por versión de cada archivo';

MERGE INTO bronze.asistente.manual AS t
USING (
  SELECT _metadata.file_path AS archivo, regexp_extract(_metadata.file_path, 'manual/([^/]+)/', 1) AS version_web,
    value AS contenido, sha2(value, 256) AS huella
  FROM read_files('/Volumes/bronze/asistente/documentos/manual/*/', format => 'text', wholeText => true, pathGlobFilter => '*.md')
) AS o
ON t.archivo = o.archivo AND t.huella = o.huella
WHEN NOT MATCHED THEN INSERT (archivo, version_web, contenido, huella, _ingested_at)
  VALUES (o.archivo, o.version_web, o.contenido, o.huella, current_timestamp());

-- ============================================================================================================
-- Silver: un paso por fila
-- ============================================================================================================

CREATE OR REPLACE TABLE silver.asistente.reemplazos
COMMENT 'Nombres, importes y lugares de ejemplo, y la palabra general que los reemplaza. Se aplican en orden'
AS SELECT orden, patron, reemplazo
FROM read_files('/Volumes/bronze/asistente/documentos/manual/reemplazos.jsonl', format => 'json',
  schema => 'orden INT, patron STRING, reemplazo STRING');

CREATE TABLE IF NOT EXISTS silver.asistente.manual_pasos (
  toma        INT NOT NULL COMMENT 'Número de toma del manual',
  paso        INT NOT NULL COMMENT 'Orden del paso en su toma',
  modulo      STRING COMMENT 'Módulo de la web',
  titulo      STRING COMMENT 'Título de la toma',
  pantalla    STRING COMMENT 'Qué se muestra',
  texto       STRING COMMENT 'Texto del paso, con los ejemplos cambiados por palabras generales',
  original    STRING COMMENT 'Texto del paso como llegó',
  version_web STRING COMMENT 'Versión de la web que describe'
)
COMMENT 'Pasos del manual. Sin tiempos, enlaces ni notas de montaje';

INSERT OVERWRITE silver.asistente.manual_pasos (toma, paso, modulo, titulo, pantalla, texto, original, version_web)
WITH vigentes AS (
  -- Solo la última lectura de cada archivo, y solo de la última versión de la web.
  SELECT * FROM bronze.asistente.manual
  QUALIFY row_number() OVER (PARTITION BY archivo ORDER BY _ingested_at DESC) = 1
),
ultima AS (
  SELECT * FROM vigentes
  QUALIFY version_web = first_value(version_web) OVER (ORDER BY _ingested_at DESC, version_web DESC)
),
tomas AS (
  SELECT version_web, regexp_extract(contenido, '# Narración de ([^\\n\\r]+)', 1) AS modulo, t.bloque
  FROM ultima, LATERAL posexplode(split(contenido, '\\n## Toma ')) AS t(n, bloque)
  WHERE t.n > 0
),
pasos AS (
  SELECT version_web, trim(modulo) AS modulo,
    CAST(regexp_extract(bloque, '^(\\d+)', 1) AS INT) AS toma,
    trim(regexp_extract(bloque, '^\\d+ — ([^\\n\\r]+)', 1)) AS titulo,
    p.n + 1 AS paso,
    p.fila
  FROM tomas, LATERAL posexplode(regexp_extract_all(bloque, '(?m)^\\| \\d\\d:\\S+ a \\S+ \\| ([^\\n]*[^\\n |])[ ]*\\|[ \\r]*$', 1)) AS p(n, fila)
),
cambios AS (
  SELECT array_sort(collect_list(struct(orden, patron, reemplazo))) AS lista FROM silver.asistente.reemplazos
)
SELECT toma, CAST(paso AS INT) AS paso, modulo,
  aggregate(lista, titulo, (t, r) -> regexp_replace(t, r.patron, r.reemplazo)) AS titulo,
  trim(split_part(fila, ' | ', 1)) AS pantalla,
  aggregate(lista, trim(split_part(fila, ' | ', 2)), (t, r) -> regexp_replace(t, r.patron, r.reemplazo)) AS texto,
  trim(split_part(fila, ' | ', 2)) AS original,
  version_web
FROM pasos CROSS JOIN cambios;

-- Control: se detiene antes de Gold si se perdió un paso, falta un texto o quedó un ejemplo sin reemplazar.
SELECT CASE
    WHEN pasos <> filas THEN raise_error(concat('El manual tiene ', filas, ' pasos y Silver tiene ', pasos))
    WHEN vacios > 0 THEN raise_error(concat(vacios, ' pasos sin texto, título o módulo'))
    WHEN pendientes > 0 THEN raise_error(concat(pendientes, ' pasos con un ejemplo sin reemplazar'))
    ELSE concat(pasos, ' pasos revisados')
  END AS control
FROM (
  SELECT count(*) AS pasos, count_if(texto = '' OR titulo = '' OR modulo = '') AS vacios,
    count_if(exists(lista, x -> texto rlike x.patron OR titulo rlike x.patron)) AS pendientes
  FROM silver.asistente.manual_pasos
  CROSS JOIN (SELECT collect_list(struct(patron)) AS lista FROM silver.asistente.reemplazos)
)
CROSS JOIN (
  -- Las filas de las tablas del archivo original que empiezan con un tiempo: una por paso.
  SELECT sum(size(regexp_extract_all(contenido, '(?m)^\\| \\d\\d:', 0))) AS filas
  FROM bronze.asistente.manual
  WHERE (archivo, huella) IN (
    SELECT archivo, max_by(huella, _ingested_at) FROM bronze.asistente.manual
    GROUP BY archivo HAVING max_by(version_web, _ingested_at) IN (SELECT version_web FROM silver.asistente.manual_pasos))
);

-- ============================================================================================================
-- Gold: un trozo por toma. El buscador sigue los cambios de esta tabla
-- ============================================================================================================

CREATE TABLE IF NOT EXISTS gold.asistente.manual (
  id              STRING NOT NULL COMMENT 'Número de toma, por ejemplo TOMA:030',
  modulo          STRING COMMENT 'Módulo de la web',
  titulo          STRING COMMENT 'Tarea que explica',
  pasos           INT COMMENT 'Cuántos pasos tiene, sin el margen',
  texto_buscar    STRING COMMENT 'Módulo, título, pasos y margen de un paso. Lo lee el buscador',
  texto_responder STRING COMMENT 'Módulo, título, pasos y margen de dos pasos. Lo lee el asistente para responder',
  version_web     STRING COMMENT 'Versión de la web que describe',
  huella          STRING COMMENT 'SHA-256 de los textos: cambia cuando cambia el contenido',
  actualizado_en  TIMESTAMP COMMENT 'Último cambio',
  CONSTRAINT manual_pk PRIMARY KEY (id)
)
COMMENT 'Manual de la web para el asistente, un trozo por toma. No tiene datos de pacientes'
TBLPROPERTIES (delta.enableChangeDataFeed = true);

MERGE INTO gold.asistente.manual AS g
USING (
  WITH tomas AS (
    SELECT toma, modulo, titulo, version_web,
      transform(array_sort(collect_list(struct(paso, texto))), x -> x.texto) AS pasos
    FROM silver.asistente.manual_pasos
    GROUP BY toma, modulo, titulo, version_web
  ),
  vecinas AS (
    SELECT *,
      coalesce(lag(pasos) OVER modulo_en_orden, array()) AS antes,
      coalesce(lead(pasos) OVER modulo_en_orden, array()) AS despues
    FROM tomas
    WINDOW modulo_en_orden AS (PARTITION BY modulo ORDER BY toma)
  ),
  textos AS (
    SELECT concat('TOMA:', lpad(toma, 3, '0')) AS id, modulo, titulo, size(pasos) AS pasos, version_web,
      concat(modulo, ' > ', titulo, '\n', array_join(concat(
        slice(antes, greatest(size(antes), 1), 1), pasos, slice(despues, 1, 1)), ' ')) AS texto_buscar,
      concat(modulo, ' > ', titulo, '\n', array_join(concat(
        slice(antes, greatest(size(antes) - 1, 1), 2), pasos, slice(despues, 1, 2)), ' ')) AS texto_responder
    FROM vecinas
  )
  SELECT *, sha2(concat_ws('|', texto_buscar, texto_responder, version_web), 256) AS huella FROM textos
) AS o
ON g.id = o.id
WHEN MATCHED AND g.huella <> o.huella THEN UPDATE SET modulo = o.modulo, titulo = o.titulo, pasos = o.pasos,
  texto_buscar = o.texto_buscar, texto_responder = o.texto_responder, version_web = o.version_web, huella = o.huella,
  actualizado_en = current_timestamp()
WHEN NOT MATCHED THEN INSERT (id, modulo, titulo, pasos, texto_buscar, texto_responder, version_web, huella, actualizado_en)
  VALUES (o.id, o.modulo, o.titulo, o.pasos, o.texto_buscar, o.texto_responder, o.version_web, o.huella, current_timestamp())
WHEN NOT MATCHED BY SOURCE THEN DELETE;
