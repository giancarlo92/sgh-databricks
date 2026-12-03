-- Caja inventada: comprobantes de las citas y de la farmacia, cuotas, ingresos, egresos, anulaciones y devoluciones.
-- Cajas: 1 a 4 de la clínica y 11 a 14 de la farmacia, una por sede. La sesión de caja es una por caja y día.
CREATE OR REPLACE TEMPORARY VIEW g_comprobantes AS
WITH clinica AS (
  SELECT cita AS comprobante, clave, sede AS caja, IF(vino, fecha, reserva) AS dia_pago,
    IF(vino, comienza - 20, minuto_reserva + 2) AS minuto, paciente, cita AS cuenta, especialidad, 1 AS origen,
    CAST(precio AS DECIMAL(10, 2)) AS original, CAST(NULL AS INT) AS farmacia, 1 AS estado_venta, desde, corte
  FROM g_citas WHERE pago
), ventas AS (
  SELECT 100000000 + v.venta, v.clave, 10 + v.sede, v.fecha, v.minuto + 4, v.paciente, v.cuenta, CAST(NULL AS INT), 2,
    l.total, v.sede, v.estado, p.desde, p.corte
  FROM g_ventas AS v
  JOIN (SELECT venta, SUM(total) AS total FROM g_ventas_lineas GROUP BY venta) AS l ON l.venta = v.venta
  CROSS JOIN g_parametros AS p
)
SELECT *, datediff(dia_pago, desde) AS dia, 15 + CAST(caja % 6 AS INT) AS cajero,
  (datediff(dia_pago, desde) + 60) * 100 + caja AS sesion,
  CASE WHEN origen = 1 AND azar(concat('anulado', clave)) < 0.02 THEN 3 WHEN estado_venta = 3 THEN 3
    WHEN estado_venta = 4 THEN 2 ELSE 1 END AS estado,
  -- Los montos altos de la clínica se pagan a veces en tres cuotas.
  origen = 1 AND azar(concat('cuotas', clave)) < IF(original >= 1000, 0.5, 0.04) AND azar(concat('anulado', clave)) >= 0.02 AS en_cuotas,
  CASE WHEN origen = 1 AND azar(concat('descuento', clave)) < 0.07 THEN CAST(original * 0.1 AS DECIMAL(10, 2)) ELSE CAST(0 AS DECIMAL(10, 2)) END AS descuento,
  CASE WHEN azar(concat('medio', clave)) < 0.6 THEN 1 WHEN azar(concat('medio', clave)) < 0.8 THEN 4
    WHEN azar(concat('medio', clave)) < 0.95 THEN 2 ELSE 3 END AS medio
FROM (SELECT * FROM clinica UNION ALL SELECT * FROM ventas);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW g_cuotas AS
SELECT c.*, n.numero, date_add(c.dia_pago, (n.numero - 1) * 15) AS vence,
  CAST(CASE WHEN n.numero = 3 THEN original - descuento - 2 * CAST((original - descuento) / 3 AS DECIMAL(10, 2))
    ELSE CAST((original - descuento) / 3 AS DECIMAL(10, 2)) END AS DECIMAL(10, 2)) AS importe,
  CASE WHEN n.numero = 1 OR (azar(concat('cuota', clave, '-', n.numero)) < 0.8 AND date_add(c.dia_pago, (n.numero - 1) * 15 + 1) < c.corte)
    THEN date_add(c.dia_pago, IF(n.numero = 1, 0, (n.numero - 1) * 15 + 1)) END AS pagada
FROM g_comprobantes AS c LATERAL VIEW explode(array(1, 2, 3)) n AS numero
WHERE c.en_cuotas;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_cash_register AS
SELECT sede AS id, concat('CJ', sede) AS code, concat('CAJA ', nombre) AS name, sede AS branch_id FROM g_sedes
UNION ALL SELECT 10 + sede, concat('CF', sede), concat('CAJA FARMACIA ', nombre), sede FROM g_sedes;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_cash_register_management AS
SELECT sesion AS id, caja AS cash_register_id, lima(MIN(dia_pago), 450) AS created_at, usuario(MIN(cajero)) AS created_by
FROM (SELECT sesion, caja, dia_pago, cajero FROM g_comprobantes
      UNION ALL SELECT (datediff(pagada, desde) + 60) * 100 + caja, caja, pagada, cajero FROM g_cuotas WHERE pagada IS NOT NULL)
GROUP BY sesion, caja;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_cash_in_out_concept AS
SELECT * FROM VALUES (1, 'C01', 'UTILES DE OFICINA', 2), (2, 'C02', 'MOVILIDAD', 2), (3, 'C03', 'LIMPIEZA', 2), (4, 'C04', 'SENCILLO', 1)
  AS t(id, code, name, in_out_type_id);

-- COMMAND ----------

-- Un egreso en 3 de cada 10 sesiones de caja y un ingreso de sencillo en 1 de cada 10.
CREATE OR REPLACE TEMPORARY VIEW origen_cash_in_out AS
SELECT id * 10 + t.tipo AS id, 33 AS commission_agent_id, CAST(10 + CAST(azar(concat('monto', id, '-', t.tipo)) * 60 AS INT) AS DECIMAL(10, 2)) AS total,
  cash_register_id, id AS cash_register_management_id, t.tipo AS in_out_type_id, created_at + INTERVAL 3 HOURS AS created_at, created_by
FROM origen_cash_register_management LATERAL VIEW explode(array(1, 2)) t AS tipo
WHERE azar(concat('movimiento', id, '-', t.tipo)) < IF(t.tipo = 2, 0.3, 0.1);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_cash_in_out_detail AS
SELECT id, id AS cash_in_out_id, IF(in_out_type_id = 1, 4, 1 + CAST(id % 3 AS INT)) AS concept_id, 1 AS quantity, total AS unit_price, total,
  created_at, created_by
FROM origen_cash_in_out;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_payment_voucher AS
SELECT comprobante AS id, 4 AS voucher_type_id, concat('T', lpad(CAST(caja AS STRING), 3, '0')) AS serie_number,
  lpad(CAST(comprobante AS STRING), 9, '0') AS voucher_number,
  concat('T', lpad(CAST(caja AS STRING), 3, '0'), '-', lpad(CAST(comprobante AS STRING), 9, '0')) AS voucher_code,
  caja AS cash_register_id, sesion AS cash_register_management_id, dia_pago AS issue_date, paciente AS affiliation_id,
  paciente AS buyer_id, original - descuento AS sub_total, CAST(0 AS DECIMAL(10, 2)) AS tax, descuento AS discount,
  original - descuento AS total, original AS original_total, medio AS payment_type_id, IF(en_cuotas, 3, NULL) AS installment_count,
  IF(origen = 2, 2, 1) AS payment_modality_type_id, IF(en_cuotas, 3, 1) AS fractionation_modality_type_id, 1 AS product_plan_id,
  CASE WHEN en_cuotas AND estado = 1 AND NOT COALESCE(q.completo, false) THEN 2 ELSE estado END AS voucher_status_type_id,
  farmacia AS pharmacy_id, cuenta AS account_number,
  IF(paciente IS NULL, NULL, concat(apellido(concat('paternop', paciente)), ' ', apellido(concat('maternop', paciente)))) AS patient_or_buyer_full_name,
  IF(paciente IS NULL, concat(nombre_hombre(clave), ' ', apellido(clave)), NULL) AS external_buyer_full_name,
  IF(paciente IS NULL, 1, 0) AS pay_by_external_buyer, origen AS voucher_origin_type_id,
  lima(dia_pago, minuto) AS created_at, IF(estado = 3, lima(dia_pago, minuto + 40), NULL) AS updated_at,
  usuario(cajero) AS created_by, IF(estado = 3, usuario(cajero), NULL) AS updated_by
FROM g_comprobantes
LEFT JOIN (SELECT comprobante, BOOL_AND(pagada IS NOT NULL) AS completo FROM g_cuotas GROUP BY comprobante) AS q USING (comprobante);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_payment_voucher_cancellation AS
SELECT comprobante AS id, comprobante AS payment_voucher_id, false AS is_past_date, usuario(33) AS authorized_by,
  'Error al registrar' AS reason, origen = 2 AS products_returned, lima(dia_pago, minuto + 40) AS cancelled_at, usuario(cajero) AS cancelled_by
FROM g_comprobantes WHERE estado = 3;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_payment_voucher_detail AS
SELECT comprobante AS id, comprobante AS payment_voucher_id, especialidad AS service_catalog_id, 1 AS quantity,
  original AS unit_price, original - descuento AS total, lima(dia_pago, minuto) AS created_at, usuario(cajero) AS created_by
FROM g_comprobantes WHERE origen = 1;

-- COMMAND ----------

-- El pago de un comprobante anulado queda inactivo. El comprobante pendiente de farmacia todavía no tiene pago.
CREATE OR REPLACE TEMPORARY VIEW origen_payment_voucher_payment AS
SELECT comprobante AS id, comprobante AS payment_voucher_id, CAST(NULL AS INT) AS installment_id, medio AS payment_type_id,
  original - descuento AS amount, IF(medio = 1, NULL, concat('OP', comprobante)) AS transaction_number, 1 AS item, estado <> 3 AS is_active,
  lima(dia_pago, minuto) AS created_at, usuario(cajero) AS created_by
FROM g_comprobantes WHERE NOT en_cuotas AND estado <> 2
UNION ALL
SELECT 1000000000 + comprobante * 10 + numero, comprobante, comprobante * 10 + numero, medio, importe,
  IF(medio = 1, NULL, concat('OQ', comprobante, '-', numero)), 1, true, lima(pagada, minuto + numero), usuario(cajero)
FROM g_cuotas WHERE pagada IS NOT NULL;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_payment_plan_installments AS
SELECT comprobante * 10 + numero AS id, comprobante AS payment_voucher_id, numero AS installment_number, importe AS installment_amount,
  vence AS due_date, pagada AS payment_date, IF(pagada IS NULL, 1, 2) AS payment_status_type_id, IF(pagada IS NULL, NULL, medio) AS payment_type_id,
  IF(pagada IS NULL, NULL, concat('T', lpad(CAST(caja AS STRING), 3, '0'))) AS serie_number,
  IF(pagada IS NULL, NULL, concat('T', lpad(CAST(caja AS STRING), 3, '0'), '-C', comprobante, '-', numero)) AS voucher_code,
  IF(pagada IS NULL, NULL, caja) AS cash_register_id,
  IF(pagada IS NULL, NULL, (datediff(pagada, desde) + 60) * 100 + caja) AS cash_register_management_id,
  lima(dia_pago, minuto) AS created_at, IF(pagada IS NULL, NULL, lima(pagada, minuto + numero)) AS updated_at,
  usuario(cajero) AS created_by, IF(pagada IS NULL, NULL, usuario(cajero)) AS updated_by
FROM g_cuotas;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_payment_status_type AS
SELECT * FROM VALUES (1, 'Pendiente'), (2, 'Pagado'), (3, 'Vencido'), (4, 'Cancelado') AS t(id, name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_payment_type AS
SELECT * FROM VALUES (1, 'Efectivo'), (2, 'Tarjeta'), (3, 'Transferencia'), (4, 'Yape/Plin') AS t(id, name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_voucher_status_type AS
SELECT * FROM VALUES (1, 'Pagado'), (2, 'Pendiente'), (3, 'Anulado') AS t(id, name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_voucher_type AS
SELECT * FROM VALUES (1, 'Recibo'), (2, 'Factura'), (3, 'Boleta'), (4, 'Ticket') AS t(id, name);

-- COMMAND ----------

-- Devoluciones de farmacia: una de cada 100 ventas cobradas, al día siguiente.
CREATE OR REPLACE TEMPORARY VIEW origen_credit_note AS
SELECT comprobante AS id, 4 AS voucher_type_id, 'N001' AS serie_number, CAST(comprobante AS STRING) AS credit_note_number,
  concat('N001-', comprobante) AS credit_note_code, comprobante AS payment_voucher_id, comprobante AS partial_return_id,
  caja AS cash_register_id, sesion AS cash_register_management_id, '07' AS reason_code, original AS sub_total,
  CAST(0 AS DECIMAL(10, 2)) AS discount, original AS total, CAST(0 AS DECIMAL(10, 2)) AS rounding, original AS delivered_amount,
  medio AS payment_type_id, usuario(33) AS authorized_by, lima(date_add(dia_pago, 1), 600) AS created_at, usuario(cajero) AS created_by
FROM g_comprobantes
WHERE origen = 2 AND estado = 1 AND azar(concat('devuelve', clave)) < 0.01 AND date_add(dia_pago, 1) < corte;
