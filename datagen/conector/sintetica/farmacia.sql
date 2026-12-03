-- Farmacia inventada: productos, almacenes, entradas, ventas, existencias y contratos de monturas.
-- Almacenes: 1 a 4, la farmacia de cada sede; 9, el almacén central.
CREATE OR REPLACE TEMPORARY VIEW g_salidas AS
SELECT *, concat('L', lpad(CAST(producto AS STRING), 3, '0'), '-0') AS lote,
  date_add(desde, IF(azar(concat('vence', producto, '-0')) < 0.08, 120, 400) + CAST(azar(concat('dias', producto, '-0')) * 300 AS INT)) AS vence
FROM g_ventas_lineas CROSS JOIN (SELECT desde FROM g_parametros);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_product AS
SELECT producto AS id, codigo AS code, codigo AS commercial_code, nombre AS name, nombre AS commercial_name, tipo AS product_type_id,
  CAST(precio * 0.6 AS DECIMAL(10, 2)) AS purchase_price,
  -- Corrección a propósito: a los 45 días sube el stock mínimo de algunos productos.
  CASE WHEN producto % 10 = 0 AND date_add(p.desde, 45) < p.corte THEN 20 ELSE 10 END AS minimum_stock,
  presentacion AS presentation, 2 AS cost_center_id,
  IF(producto % 10 = 0 AND date_add(p.desde, 45) < p.corte, lima(date_add(p.desde, 45), 600), NULL) AS updated_at
FROM g_productos CROSS JOIN g_parametros AS p;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_product_plan AS
SELECT producto AS id, producto AS product_id, 1 AS product_plan_id, precio AS unit_price FROM g_productos;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_product_type AS
SELECT * FROM VALUES (1, 'Medicamento'), (2, 'Insumo'), (3, 'Equipo Médico') AS t(product_type_id, product_type_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_warehouse AS
SELECT sede AS id, concat('FARMACIA ', nombre) AS name, 2 AS local_type_id, sede AS branch_id FROM g_sedes
UNION ALL SELECT 9, 'ALMACEN CENTRAL', 1, 1;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_warehouse_concept_type AS
SELECT * FROM VALUES (1, 'Compra'), (4, 'Ajuste inventario'), (10, 'Dispensación Pre-Venta'), (12, 'Devolución de Dispensación')
  AS t(concept_type_id, concept_type_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_warehouse_document_type AS
SELECT * FROM VALUES (1, 'Orden de compra'), (14, 'Inventario'), (15, 'Comprobante de Caja') AS t(document_type_id, document_type_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_dispensation_prescription_type AS
SELECT * FROM VALUES (1, 'Receta Interna'), (2, 'Receta Externa'), (3, 'Sin Receta') AS t(id, name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_dispensation_sale_status AS
SELECT * FROM VALUES (1, 'Cobrada'), (2, 'Devuelta'), (3, 'Anulada'), (4, 'Pendiente') AS t(id, name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_dispensation_sale_type AS
SELECT * FROM VALUES (1, 'Pre-Venta Externo'), (2, 'Pre-Venta Afiliado'), (3, 'Venta Directa') AS t(id, name);

-- COMMAND ----------

-- La preventa de una receta queda cobrada (2) o pendiente (1), según su venta.
CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_dispensation_pre_sale AS
SELECT v.venta AS id, concat('PV-', v.venta) AS pre_sale_code, v.tipo AS sale_type_id, IF(v.tipo = 2, 1, 2) AS prescription_type_id,
  CASE v.estado WHEN 1 THEN 2 WHEN 3 THEN 3 ELSE 1 END AS pre_sale_status_id, v.sede AS pharmacy_id, v.paciente AS affiliation_id,
  v.cuenta AS account_number, IF(v.tipo = 1, concat(nombre_hombre(v.clave), ' ', apellido(v.clave)), NULL) AS external_full_name,
  1 AS product_plan_id, v.medico_id AS prescriber_id, IF(v.tipo = 2, v.fecha, NULL) AS prescription_date, l.total,
  v.venta AS reference_sale_id, lima(v.fecha, v.minuto) AS created_at, usuario(CAST(29 + v.sede % 4 AS INT)) AS created_by
FROM g_ventas AS v JOIN (SELECT venta, SUM(total) AS total FROM g_ventas_lineas GROUP BY venta) AS l USING (venta);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_dispensation_pre_sale_detail AS
SELECT linea AS id, venta AS pre_sale_id, item, producto AS product_id, cantidad AS quantity, precio AS price, total,
  lima(fecha, minuto) AS created_at, usuario(CAST(29 + sede % 4 AS INT)) AS created_by
FROM g_ventas_lineas;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_dispensation_sale AS
SELECT id, concat('VT-', id) AS sale_code, sale_type_id, prescription_type_id, v.estado AS sale_status_id, id AS pre_sale_id, pharmacy_id,
  affiliation_id, account_number, external_full_name, product_plan_id, prescriber_id, prescription_date, total,
  id AS reference_movement_id, 100000000 + id AS reference_voucher_id, created_at + INTERVAL 3 MINUTES AS created_at, created_by
FROM origen_pharmacy_dispensation_pre_sale JOIN (SELECT venta, estado FROM g_ventas) AS v ON v.venta = id;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_dispensation_sale_detail AS
SELECT id, pre_sale_id AS sale_id, item, product_id, quantity, price,
  -- Error a propósito: 2 de cada 1000 líneas no cuadran con cantidad por precio. Silver las publica con advertencia.
  IF(azar(concat('no cuadra', id)) < 0.002, total + 1, total) AS total, created_at + INTERVAL 3 MINUTES AS created_at, created_by
FROM origen_pharmacy_dispensation_pre_sale_detail;

-- COMMAND ----------

-- Entradas (inventario inicial y compras) y salidas por venta. La venta anulada devuelve sus unidades.
CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_warehouse_movement AS
SELECT movimiento AS id, concat('E-', movimiento) AS movement_number, 'E' AS movement_type, 9 AS origin_id, sede AS destination_id,
  IF(dia = 0, 4, 1) AS concept_type_id, IF(dia = 0, 14, 1) AS document_type_id, concat('DOC-', movimiento) AS document_number,
  true AS is_warehouse, CAST(SUM(precio * 0.6 * cantidad) AS DECIMAL(12, 2)) AS total, CAST(NULL AS INT) AS reference_movement_id,
  lima(MIN(fecha), 480) AS created_at, usuario(33) AS created_by
FROM g_entradas GROUP BY movimiento, sede, dia
UNION ALL
SELECT venta, concat('S-', venta), 'S', sede, 9, 10, 15, concat('VT-', venta), false, SUM(total), NULL, lima(MIN(fecha), MIN(minuto) + 3),
  usuario(CAST(29 + sede % 4 AS INT))
FROM g_salidas GROUP BY venta, sede
UNION ALL
SELECT 200000000 + venta, concat('D-', venta), 'E', 9, sede, 12, 15, concat('VT-', venta), false, SUM(total), venta, lima(MIN(fecha), MIN(minuto) + 44),
  usuario(CAST(29 + sede % 4 AS INT))
FROM g_salidas WHERE estado = 3 GROUP BY venta, sede;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_warehouse_movement_detail AS
SELECT linea AS id, movimiento AS movement_id, producto AS pharmacy_product_id, codigo AS code, cantidad AS quantity,
  CAST(precio * 0.6 AS DECIMAL(10, 2)) AS price, CAST(precio * 0.6 * cantidad AS DECIMAL(12, 2)) AS total, vence AS expiration_date, lote AS lot,
  presentacion AS presentation, lima(fecha, 480) AS created_at, usuario(33) AS created_by
FROM g_entradas
UNION ALL
SELECT linea, venta, producto, codigo, cantidad, precio, total, vence, lote, presentacion, lima(fecha, minuto + 3), usuario(CAST(29 + sede % 4 AS INT))
FROM g_salidas
UNION ALL
SELECT 1100000000 + linea, 200000000 + venta, producto, codigo, cantidad, precio, total, vence, lote, presentacion, lima(fecha, minuto + 44),
  usuario(CAST(29 + sede % 4 AS INT))
FROM g_salidas WHERE estado = 3;

-- COMMAND ----------

-- Existencias por lote: la suma de las entradas y salidas. Los pocos saldos negativos quedan con advertencia en Silver.
CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_warehouse_stock_detail AS
SELECT sede * 100000000 + MIN(dia_lote) * 1000 + producto AS id, sede AS pharmacy_warehouse_id, producto AS product_id,
  CAST(SUM(cantidad) AS INT) AS quantity, lote AS lot, vence AS expiration_date, MIN(precio) AS price, lima(MAX(fecha), 1300) AS updated_at
FROM (
  SELECT sede, producto, dia AS dia_lote, lote, vence, cantidad, precio, fecha FROM g_entradas
  UNION ALL SELECT sede, producto, 0, lote, vence, -cantidad, precio, fecha FROM g_salidas WHERE estado <> 3
)
GROUP BY sede, producto, lote, vence;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_pharmacy_warehouse_stock AS
SELECT pharmacy_warehouse_id * 1000 + product_id AS id, pharmacy_warehouse_id, product_id, CAST(SUM(quantity) AS INT) AS quantity,
  MIN(price) AS price, MAX(updated_at) AS updated_at
FROM origen_pharmacy_warehouse_stock_detail GROUP BY pharmacy_warehouse_id, product_id;

-- COMMAND ----------

-- Contratos de monturas: algunos pacientes con refracción compran lentes.
CREATE OR REPLACE TEMPORARY VIEW origen_frame_contract AS
SELECT cita AS id, sede AS branch_id, CAST(cita AS INT) AS contract_number, fecha AS issue_date, paciente AS affiliation_id, 1 AS document_type_id,
  CAST(70000000 + paciente AS STRING) AS document_number, concat('PACIENTE ', paciente) AS patient_name, 35 AS patient_age, 1 AS product_plan_id,
  p.precio + 150 AS total, CAST(50 AS DECIMAL(10, 2)) AS advance_payment, date_add(fecha, 7) AS delivery_date, CAST(0 AS DECIMAL(10, 2)) AS discount,
  p.precio + 100 AS balance, lima(fecha, minuto_consulta + 30) AS created_at, usuario(CAST(29 + sede % 4 AS INT)) AS created_by
FROM g_encuentros JOIN g_productos AS p ON p.producto = 61 + cita % 30
WHERE con_refraccion AND estado = 3 AND azar(concat('montura', clave)) < 0.12;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_frame_contract_detail AS
SELECT id, id AS frame_contract_id, 1 AS item, CAST(61 + id % 30 AS INT) AS product_id, 1 AS quantity, total AS price, total
FROM origen_frame_contract;
