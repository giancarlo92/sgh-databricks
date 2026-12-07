-- Precios, existencias y movimientos para el asistente. Son vistas: leen el dato al momento y no guardan copias.
--   No tienen pacientes ni precios de compra.

CREATE OR REPLACE VIEW gold.asistente.precios
COMMENT 'Precio vigente en plan particular de cada producto y servicio. Precio vacío: existe, pero no tiene precio'
AS
SELECT 'producto' AS tipo, p.producto_id, p.codigo_producto AS codigo, trim(p.nombre_producto) AS nombre, l.unit_price AS precio
FROM gold.farmacia.dim_producto AS p
LEFT JOIN silver.farmacia.pharmacy_product_plan AS l ON l.product_id = p.producto_id AND l.is_active AND l.__END_AT IS NULL
  AND l.product_plan_id IN (SELECT id FROM silver.configuracion.product_plan WHERE name = 'PLAN PARTICULAR' AND is_active AND __END_AT IS NULL)
WHERE p.producto_activo
UNION ALL
SELECT 'servicio', NULL, s.codigo, trim(s.nombre), a.importe_arancel
FROM gold.configuracion.dim_servicio AS s
LEFT JOIN gold.configuracion.arancel_vigente AS a ON a.servicio_id = s.servicio_id AND a.activo AND a.vigente_hasta IS NULL
  AND a.plan_id IN (SELECT id FROM silver.configuracion.product_plan WHERE name = 'PLAN PARTICULAR' AND is_active AND __END_AT IS NULL)
WHERE s.activo;

CREATE OR REPLACE VIEW gold.asistente.lotes
COMMENT 'Lotes con unidades del último corte completo. Solo en los códigos MED el vencimiento quita unidades disponibles'
AS
SELECT s.producto_id, s.codigo_producto AS codigo, trim(s.producto) AS nombre, p.nombre_comercial, a.almacen, s.lote, s.unidades, s.fecha_vencimiento,
  s.codigo_producto LIKE 'MED%' AND s.producto NOT LIKE 'LENTES%' AS es_medicina,
  s.codigo_producto LIKE 'MED%' AND s.fecha_vencimiento < current_date() AS vencido,
  s.fecha_operativa AS fecha_corte
FROM gold.farmacia.stock_corte AS s
JOIN gold.farmacia.dim_almacen AS a ON a.almacen_id = s.almacen_id
JOIN gold.farmacia.dim_producto AS p ON p.producto_id = s.producto_id AND p.producto_activo
WHERE s.es_ultimo_corte_completo AND s.grano = 'lote' AND s.unidades > 0;

CREATE OR REPLACE VIEW gold.asistente.existencias
COMMENT 'Unidades disponibles y vencidas de cada producto en cada almacén, del último corte completo'
AS
WITH por_lote AS (
  SELECT producto_id, almacen, sum(IF(vencido, 0, unidades)) AS disponibles, sum(IF(vencido, unidades, 0)) AS vencidas
  FROM gold.asistente.lotes GROUP BY ALL
)
SELECT s.producto_id, s.codigo_producto AS codigo, trim(s.producto) AS nombre, p.nombre_comercial, a.almacen,
  coalesce(l.disponibles, 0) AS disponibles, coalesce(l.vencidas, 0) AS vencidas, s.stock_minimo AS minimo,
  coalesce(l.disponibles, 0) < s.stock_minimo AS bajo_minimo, s.codigo_producto LIKE 'MED%' AND s.producto NOT LIKE 'LENTES%' AS es_medicina, s.fecha_operativa AS fecha_corte
FROM gold.farmacia.stock_corte AS s
JOIN gold.farmacia.dim_almacen AS a ON a.almacen_id = s.almacen_id
JOIN gold.farmacia.dim_producto AS p ON p.producto_id = s.producto_id AND p.producto_activo
LEFT JOIN por_lote AS l ON l.producto_id = s.producto_id AND l.almacen = a.almacen
WHERE s.es_ultimo_corte_completo AND s.grano = 'producto';

CREATE OR REPLACE VIEW gold.asistente.movimientos
COMMENT 'Entradas y salidas de cada producto por día, almacén y motivo. Sin pacientes'
AS
SELECT k.producto_id, p.codigo_producto AS codigo, a.almacen, k.fecha_operativa AS fecha, k.concepto,
  sum(k.entradas) AS entradas, sum(k.salidas) AS salidas
FROM gold.farmacia.fact_kardex AS k
JOIN gold.farmacia.dim_almacen AS a ON a.almacen_id = k.almacen_id
JOIN gold.farmacia.dim_producto AS p ON p.producto_id = k.producto_id AND p.producto_activo
WHERE k.linea_activa
GROUP BY ALL;

-- Quién puede usarlo: toda persona con un rol. La vista no muestra el rol.
CREATE OR REPLACE VIEW gold.asistente.acceso
COMMENT 'Correos que pueden usar el asistente'
AS SELECT lower(usuario) AS usuario FROM gold.seguridad.usuarios WHERE rol IS NOT NULL;

-- Para encontrar un producto por su código, o una medicina por su marca, sin tildes ni signos.
CREATE OR REPLACE VIEW gold.asistente.nombres
COMMENT 'Código, marca y ficha de cada producto del asistente'
AS
SELECT p.id, d.producto_id, lower(d.codigo_producto) AS codigo,
  IF(d.codigo_producto LIKE 'MED%' AND length(trim(d.nombre_comercial)) >= 4 AND d.nombre_comercial NOT IN ('AMPOLLA', 'LENTES DE CONTACTO'),
    trim(regexp_replace(translate(lower(d.nombre_comercial), 'áéíóúü', 'aeiouu'), '[^a-z0-9ñ-]+', ' ')), NULL) AS nombre,
  concat('FICHA:', f.id) AS ficha,
  trim(d.nombre_comercial) AS marca,
  -- La concentración del nombre, en %: 2 mg/ml es 0,2 %. Vacía si el nombre no la dice o dice más de una.
  CASE WHEN size(regexp_extract_all(d.nombre_producto, '([0-9.]+) ?(?:%|mg/ml)', 1)) = 1
    THEN CAST(regexp_extract(d.nombre_producto, '([0-9.]+) ?(?:%|mg/ml)', 1) AS DECIMAL(9, 4)) / IF(d.nombre_producto LIKE '%mg/ml%', 10, 1) END AS concentracion
FROM gold.asistente.productos AS p
JOIN gold.farmacia.dim_producto AS d ON array_contains(p.productos, d.producto_id)
LEFT JOIN silver.asistente.fichas AS f ON array_contains(f.productos, d.codigo_producto);

CREATE OR REPLACE VIEW gold.asistente.optica
COMMENT 'Lunas y monturas con sus rasgos y la medida que cubre cada luna. Sirve para elegir por requisitos, sin adivinar'
AS
SELECT p.producto_id, p.codigo_producto AS codigo, trim(p.nombre_producto) AS nombre, max(p.nombre_comercial) AS marca, p.codigo_producto LIKE 'LUN%' AS es_luna,
  concat_ws(', ', lower(trim(p.nombre_producto)), string_agg(g.palabras, ', ')) AS rasgos,
  try_cast(regexp_extract(p.nombre_producto, '[(]([0-9]+)-([0-9]+)[)]', 1) AS DOUBLE) AS medida_desde,
  try_cast(regexp_extract(p.nombre_producto, '[(]([0-9]+)-([0-9]+)[)]', 2) AS DOUBLE) AS medida_hasta
FROM gold.farmacia.dim_producto AS p
LEFT JOIN silver.asistente.glosario AS g ON concat_ws(' ', upper(p.nombre_producto), upper(p.nombre_comercial)) RLIKE g.patron
WHERE p.producto_activo AND p.codigo_producto RLIKE '^(LUN|MON|MOT)'
GROUP BY p.producto_id, p.codigo_producto, p.nombre_producto;

CREATE OR REPLACE VIEW gold.asistente.servicios
COMMENT 'Cómo se pide cada servicio. Los combinados juntan dos cirugías y solo valen si se piden las dos'
AS
SELECT s.codigo, trim(s.nombre) AS nombre, g.patron, g.pregunta,
  s.nombre RLIKE 'FACO' AND s.nombre RLIKE '[+]|VPP|VITRECTOMIA' AS combinado
FROM gold.configuracion.dim_servicio AS s
JOIN silver.asistente.glosario AS g ON s.nombre RLIKE g.patron
WHERE s.activo AND g.pregunta IS NOT NULL;

-- Agenda: turnos, horas libres y cuántas citas hay. Según la última carga y sin pacientes.
CREATE OR REPLACE VIEW gold.asistente.agenda
COMMENT 'Un cupo por fila: día, sede, especialidad, médico, hora de Lima y si está libre. Según la última carga; sin pacientes'
AS
SELECT c.fecha_programada AS fecha, s.nombre AS sede, trim(c.especialidad) AS especialidad, trim(p.nombre) AS medico,
  date_format(from_utc_timestamp(c.inicio_cupo, 'America/Lima'), 'HH:mm') AS hora,
  date_format(from_utc_timestamp(c.fin_cupo, 'America/Lima'), 'HH:mm') AS hora_fin,
  NOT c.es_ocupado AS libre
FROM gold.agendamiento_medico.capacidad_medica AS c
LEFT JOIN gold.configuracion.dim_sede AS s ON s.sede_id = c.sede_id
LEFT JOIN gold.personal.dim_profesional AS p ON p.profesional_id = c.profesional_id;

CREATE OR REPLACE VIEW gold.asistente.citas
COMMENT 'Citas por día, sede, especialidad y médico: total, canceladas, reprogramadas, atendidas y no vinieron. Sin pacientes'
AS
SELECT f.fecha_programada AS fecha, s.nombre AS sede, trim(f.especialidad) AS especialidad, trim(p.nombre) AS medico,
  count(*) AS citas, count_if(f.es_cancelada) AS canceladas, count_if(f.es_reprogramada) AS reprogramadas,
  count_if(f.es_atendida) AS atendidas, count_if(f.es_ausente) AS no_vinieron
FROM gold.agendamiento_medico.fact_citas AS f
LEFT JOIN gold.configuracion.dim_sede AS s ON s.sede_id = f.sede_id
LEFT JOIN gold.personal.dim_profesional AS p ON p.profesional_id = f.profesional_id
WHERE f.es_citada
GROUP BY ALL;
