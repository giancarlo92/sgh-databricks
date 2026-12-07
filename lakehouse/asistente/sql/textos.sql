-- Los demás textos del asistente: fichas de medicamentos, normas, productos y servicios.
--   No guarda precios, existencias, citas ni pacientes: eso se consulta al momento.
-- Volumen bronze.asistente.documentos: textos/fichas.jsonl, textos/normas.jsonl y textos/limites.jsonl. Productos y servicios salen de Gold.
-- Corre después de manual.sql, que crea los esquemas y el volumen.

CREATE TABLE IF NOT EXISTS bronze.asistente.textos (
  archivo      STRING COMMENT 'Ruta del archivo en el volumen',
  contenido    STRING COMMENT 'Texto completo, sin cambios',
  huella       STRING COMMENT 'SHA-256 del texto',
  _ingested_at TIMESTAMP COMMENT 'Cuándo se leyó'
)
COMMENT 'Fichas y normas tal como llegaron, una fila por versión de cada archivo';

MERGE INTO bronze.asistente.textos AS t
USING (
  SELECT _metadata.file_path AS archivo, value AS contenido, sha2(value, 256) AS huella
  FROM read_files('/Volumes/bronze/asistente/documentos/textos/', format => 'text', wholeText => true, pathGlobFilter => '*.jsonl')
) AS o
ON t.archivo = o.archivo AND t.huella = o.huella
WHEN NOT MATCHED THEN INSERT (archivo, contenido, huella, _ingested_at) VALUES (o.archivo, o.contenido, o.huella, current_timestamp());

-- ============================================================================================================
-- Silver: una fila por ficha y por norma, de la última lectura de cada archivo
-- ============================================================================================================

CREATE OR REPLACE TABLE silver.asistente.fichas
COMMENT 'Fichas de medicamentos, resumidas de etiquetas de otros países. Solo para probar'
AS SELECT f.* FROM (
  SELECT from_json(linea, 'id STRING, titulo STRING, concentracion STRING, fuente STRING, para_que STRING, no_usar STRING, lentes_contacto STRING, despues_abrir STRING, ver_medico STRING, receta STRING, productos ARRAY<STRING>') AS f
  FROM (SELECT max_by(contenido, _ingested_at) AS contenido FROM bronze.asistente.textos WHERE archivo LIKE '%/fichas.jsonl'),
    LATERAL explode(split(contenido, '\n')) AS l(linea)
  WHERE trim(linea) <> ''
);

CREATE OR REPLACE TABLE silver.asistente.normas
COMMENT 'Normas de prueba, con todas sus versiones'
AS SELECT n.* FROM (
  SELECT from_json(linea, 'id STRING, titulo STRING, vigente_desde DATE, vigente_hasta DATE, texto STRING') AS n
  FROM (SELECT max_by(contenido, _ingested_at) AS contenido FROM bronze.asistente.textos WHERE archivo LIKE '%/normas.jsonl'),
    LATERAL explode(split(contenido, '\n')) AS l(linea)
  WHERE trim(linea) <> ''
);

CREATE OR REPLACE TABLE silver.asistente.limites
COMMENT 'Lo que la web no deja hacer en cada tarea, cuando el manual no lo dice'
AS SELECT n.* FROM (
  SELECT from_json(linea, 'id STRING, tarea STRING, limite STRING') AS n
  FROM (SELECT max_by(contenido, _ingested_at) AS contenido FROM bronze.asistente.textos WHERE archivo LIKE '%/limites.jsonl'),
    LATERAL explode(split(contenido, '
')) AS l(linea)
  WHERE trim(linea) <> ''
);

-- Control: se detiene si falta un dato o una ficha nombra un producto que no existe o está inactivo.
SELECT CASE
    WHEN malas > 0 THEN raise_error(concat(malas, ' fichas o normas incompletas'))
    WHEN perdidos > 0 THEN raise_error(concat(perdidos, ' productos de las fichas no existen o están inactivos'))
    ELSE concat(fichas, ' fichas y ', normas, ' normas revisadas')
  END AS control
FROM (SELECT count(*) AS fichas, count_if(id IS NULL OR para_que IS NULL OR fuente IS NULL) AS malas_f FROM silver.asistente.fichas)
CROSS JOIN (SELECT count(*) AS normas, count_if(id IS NULL OR texto IS NULL OR vigente_desde IS NULL) AS malas_n FROM silver.asistente.normas)
CROSS JOIN LATERAL (SELECT malas_f + malas_n AS malas)
CROSS JOIN (
  SELECT count_if(p.codigo_producto IS NULL) AS perdidos
  FROM (SELECT explode(productos) AS codigo FROM silver.asistente.fichas) AS f
  LEFT JOIN gold.farmacia.dim_producto AS p ON p.codigo_producto = f.codigo AND p.producto_activo
);

-- Palabras de todos los días para los nombres técnicos. Ayudan a encontrar. La clínica debe confirmarlas.
CREATE OR REPLACE TABLE silver.asistente.glosario
COMMENT 'Cómo dice la gente lo que el catálogo escribe en técnico o abreviado'
AS SELECT * FROM VALUES
  ('FOTOMATIC|TRANSITIONS', 'se oscurece con el sol', NULL),
  ('FILTRO (LUZ )?AZUL|\\bFLA\\b', 'para pantallas, computadora y celular', NULL),
  ('MONOFOCAL', 'para ver a una sola distancia, de lejos o de cerca', NULL),
  ('BIFOCAL', 'para ver de lejos y de cerca', NULL),
  ('MULTIFOCAL', 'progresiva, para ver de lejos, a media distancia y de cerca', NULL),
  ('ANTIREFLEX|\\bAR\\b', 'antirreflejo', NULL),
  ('(^|GOMA ?| )FLEX\\b|GOMAFLEX', 'flexible', NULL),
  ('KIDS', 'para niños', NULL),
  ('\\bROSA(DO)?\\b', 'rosado', NULL),
  ('REFRACCION', 'medir la vista', 'refraccion|medir[a-z]* (de )?la vista|medida de la vista'),
  ('\\bOCT\\b', 'tomografía del ojo', '\\boct\\b|tomografia'),
  ('NERVIO', 'nervio del ojo, nervio óptico', 'nervio'),
  ('FACO', 'operación de catarata', '\\bfaco|catarata'),
  ('VPP|VITRECTOMIA', 'vitrectomía', '\\bvpp\\b|vitrectomia'),
  ('\\bSLT\\b', 'láser para el glaucoma', '\\bslt\\b'),
  ('PTERIGION', 'carnosidad', 'pterigion|carnosidad'),
  ('CHALAZION', 'bulto en el párpado', 'chalazion|bulto'),
  ('BLEFAROPLASTIA', 'operación de párpados', 'blefaroplastia'),
  ('ESTRABISMO', 'ojos desviados', 'estrabismo|desviad'),
  ('PRESION INTRAOCULAR', 'presión del ojo', 'presion (del ojo|intraocular)'),
  ('PERIMETRIA', 'campo visual', 'perimetria|campo visual')
AS g(patron, palabras, pregunta);

-- ============================================================================================================
-- Gold: una fila por texto, en dos tablas con su buscador cada una.
--   Los productos van aparte: son muchos más y taparían a las fichas, las normas y los servicios.
-- ============================================================================================================

CREATE TABLE IF NOT EXISTS gold.asistente.textos (
  id              STRING NOT NULL COMMENT 'Tipo y código, por ejemplo SERV:028, NORMA:N01 o FICHA:latanoprost',
  tipo            STRING COMMENT 'ficha, norma, límite o servicio',
  titulo          STRING COMMENT 'Nombre',
  texto_buscar    STRING COMMENT 'Lo lee el buscador',
  texto_responder STRING COMMENT 'Lo lee el asistente para responder',
  fuente          STRING COMMENT 'De dónde salió',
  huella          STRING COMMENT 'SHA-256 del contenido: cambia cuando cambia el texto',
  actualizado_en  TIMESTAMP COMMENT 'Último cambio',
  CONSTRAINT textos_pk PRIMARY KEY (id)
)
COMMENT 'Fichas, normas, límites de la web y servicios para el asistente. Sin precios ni pacientes'
TBLPROPERTIES (delta.enableChangeDataFeed = true);

CREATE TABLE IF NOT EXISTS gold.asistente.productos (
  id              STRING NOT NULL COMMENT 'PROD: y su código, o LUNAS: y la familia',
  titulo          STRING COMMENT 'Nombre',
  productos       ARRAY<INT> COMMENT 'producto_id de la fila: uno, o varios en una familia de lunas',
  texto_buscar    STRING COMMENT 'Lo lee el buscador',
  texto_responder STRING COMMENT 'Lo lee el asistente para responder',
  fuente          STRING COMMENT 'De dónde salió',
  huella          STRING COMMENT 'SHA-256 del contenido: cambia cuando cambia el texto',
  actualizado_en  TIMESTAMP COMMENT 'Último cambio',
  CONSTRAINT productos_pk PRIMARY KEY (id)
)
COMMENT 'Productos en venta para el asistente. Sin precios ni existencias'
TBLPROPERTIES (delta.enableChangeDataFeed = true);

MERGE INTO gold.asistente.textos AS g
USING (
  WITH de_ficha AS (
    SELECT f.*, array_join(array_sort(collect_list(concat(p.nombre_comercial, ' (', p.codigo_producto, '): ', trim(p.nombre_producto)))), '; ') AS en_venta
    FROM silver.asistente.fichas AS f LEFT JOIN LATERAL explode(f.productos) AS x(codigo) ON true
    LEFT JOIN gold.farmacia.dim_producto AS p ON p.codigo_producto = x.codigo AND p.producto_activo
    GROUP BY ALL
  ),
  unidas AS (
    SELECT concat('FICHA:', id) AS id, 'ficha' AS tipo, titulo,
      concat_ws(' ', concat('Ficha de ', titulo, coalesce(concat(' ', concentracion), ''), '.'), concat('Sirve para: ', para_que, '.'),
        concat('Productos: ', nullif(en_venta, ''), '.')) AS texto_buscar,
      concat_ws(' ', concat('Ficha de ', titulo, coalesce(concat(' ', concentracion), ''), ' (de otro país, solo para probar).'),
        concat('Sirve para: ', para_que, '.'), concat('No usar: ', no_usar, '.'), concat('Lentes de contacto: ', lentes_contacto, '.'),
        concat('Después de abrir: ', despues_abrir, '.'), concat('Ver al médico: ', ver_medico, '.'), concat('Receta: ', receta, '.'),
        concat('Productos: ', nullif(en_venta, ''), '.')) AS texto_responder,
      fuente
    FROM de_ficha
    UNION ALL
    SELECT id, 'norma', titulo, concat('Norma: ', titulo, '. ', texto),
      concat('Norma ', replace(id, 'NORMA:', ''), ': ', titulo, '. ', texto, ' Vigente desde ', vigente_desde, '. Norma inventada, solo para probar.'),
      id
    FROM silver.asistente.normas
    WHERE current_date() BETWEEN vigente_desde AND coalesce(vigente_hasta, current_date())
    UNION ALL
    SELECT id, 'limite', tarea, concat('Límite de la web. ', tarea, ': ', limite, ' No me deja, sale un aviso o no puedo.'),
      concat('Límite de la web. ', tarea, ': ', limite), 'Guía de la web'
    FROM silver.asistente.limites
    UNION ALL
    SELECT concat('SERV:', s.codigo), 'servicio', trim(s.nombre),
      concat(IF(s.es_procedimiento_quirurgico, 'Cirugía o procedimiento', 'Servicio'), ': ', trim(s.nombre), coalesce(concat('. ', string_agg(g.palabras, ', ') WITHIN GROUP (ORDER BY g.palabras)), '')),
      concat('Servicio ', s.codigo, ': ', trim(s.nombre), '.', coalesce(concat(' En palabras comunes: ', string_agg(g.palabras, ', ') WITHIN GROUP (ORDER BY g.palabras), '.'), ''),
        -- Dos cirugías en un mismo servicio: solo vale si la orden nombra las dos.
        IF(s.nombre RLIKE 'FACO' AND s.nombre RLIKE '[+]|VPP|VITRECTOMIA', ' Combinada con otra cirugía: solo si la orden nombra las dos.', '')),
      'gold.configuracion.dim_servicio'
    FROM gold.configuracion.dim_servicio AS s
    LEFT JOIN silver.asistente.glosario AS g ON s.nombre RLIKE g.patron
    WHERE s.activo
    GROUP BY s.codigo, s.nombre, s.es_procedimiento_quirurgico
  )
  SELECT *, sha2(concat_ws('|', tipo, texto_buscar, texto_responder, fuente), 256) AS huella FROM unidas
) AS o
ON g.id = o.id
WHEN MATCHED AND g.huella <> o.huella THEN UPDATE SET tipo = o.tipo, titulo = o.titulo, texto_buscar = o.texto_buscar,
  texto_responder = o.texto_responder, fuente = o.fuente, huella = o.huella, actualizado_en = current_timestamp()
WHEN NOT MATCHED THEN INSERT (id, tipo, titulo, texto_buscar, texto_responder, fuente, huella, actualizado_en)
  VALUES (o.id, o.tipo, o.titulo, o.texto_buscar, o.texto_responder, o.fuente, o.huella, current_timestamp())
WHEN NOT MATCHED BY SOURCE THEN DELETE;

-- Las lunas que solo cambian de serie o de campo van juntas: si no, la misma luna llena toda la lista.
MERGE INTO gold.asistente.productos AS g
USING (
  WITH activos AS (
    SELECT *, trim(nombre_producto) AS nombre, count(*) OVER (PARTITION BY codigo_producto) > 1 AS codigo_repetido,
      IF(codigo_producto LIKE 'LUN%', nullif(regexp_extract(trim(nombre_producto), '^(.*?) *- *(?:[0-9] SERIE|CAMPO).*$', 1), ''), NULL) AS familia
    FROM gold.farmacia.dim_producto WHERE producto_activo
  ),
  filas AS (
    SELECT coalesce(concat('LUNAS:', familia), concat('PROD:', codigo_producto, IF(codigo_repetido, concat('#', producto_id), ''))) AS id,
      coalesce(familia, nombre) AS titulo,
      CASE WHEN max(codigo_producto) LIKE 'MON%' OR max(codigo_producto) LIKE 'MOT%' THEN 'Montura de lentes'
           WHEN max(codigo_producto) LIKE 'LUN%' THEN 'Luna para lentes' ELSE max(tipo_producto) END AS clase,
      max(nullif(trim(nombre_comercial), nombre)) AS marca,
      array_sort(collect_list(producto_id)) AS productos,
      array_join(transform(array_sort(collect_list(struct(codigo_producto, nombre, nombre_comercial))),
        x -> IF(familia IS NULL, concat(x.nombre_comercial, ' (', x.codigo_producto, '): ', x.nombre),
                concat(trim(regexp_replace(x.nombre, '^.*?- *(?=[0-9] SERIE|CAMPO)', '')), ' (', x.codigo_producto, ')'))), '; ') AS detalle,
      max(codigo_producto) AS codigo, familia
    FROM activos GROUP BY ALL
  ),
  con_palabras AS (
    SELECT f.id, f.titulo, f.clase, f.marca, f.productos, f.detalle, f.codigo, f.familia,
      string_agg(g.palabras, ', ') WITHIN GROUP (ORDER BY g.palabras) AS palabras
    FROM filas AS f LEFT JOIN silver.asistente.glosario AS g ON f.titulo RLIKE g.patron
    GROUP BY ALL
  ),
  unidas AS (
    SELECT p.id, p.titulo, p.productos,
      concat_ws('. ', concat(p.clase, ': ', p.titulo), concat('Marca: ', p.marca), p.palabras, concat('Sirve para: ', f.para_que)) AS texto_buscar,
      concat_ws(' ', concat(p.clase, IF(p.familia IS NULL, ' ', concat(' ', p.familia, '. Opciones: ')), p.detalle, '.'),
        concat('En palabras comunes: ', p.palabras, '.'),
        CASE WHEN p.familia LIKE 'MULTIFOCAL%' THEN NULL WHEN p.familia IS NOT NULL THEN 'Entre paréntesis, la medida que cubre cada serie.' END,
        CASE WHEN f.id IS NOT NULL THEN concat('Su ficha es FICHA:', f.id, ', de concentración ', f.concentracion, '.')
             WHEN p.clase = 'Medicamento' THEN 'No tiene ficha.' END) AS texto_responder,
      'gold.farmacia.dim_producto' AS fuente
    FROM con_palabras AS p
    LEFT JOIN silver.asistente.fichas AS f ON p.familia IS NULL AND array_contains(f.productos, p.codigo)
  )
  SELECT *, sha2(concat_ws('|', texto_buscar, texto_responder, fuente, to_json(productos)), 256) AS huella FROM unidas
) AS o
ON g.id = o.id
WHEN MATCHED AND g.huella <> o.huella THEN UPDATE SET titulo = o.titulo, productos = o.productos, texto_buscar = o.texto_buscar,
  texto_responder = o.texto_responder, fuente = o.fuente, huella = o.huella, actualizado_en = current_timestamp()
WHEN NOT MATCHED THEN INSERT (id, titulo, productos, texto_buscar, texto_responder, fuente, huella, actualizado_en)
  VALUES (o.id, o.titulo, o.productos, o.texto_buscar, o.texto_responder, o.fuente, o.huella, current_timestamp())
WHEN NOT MATCHED BY SOURCE THEN DELETE;
