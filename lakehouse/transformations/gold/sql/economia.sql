-- Los timestamps de Silver están en UTC. Las fechas operativas se calculan en America/Lima.

CREATE TEMPORARY VIEW economia_comprobantes AS
WITH anulaciones AS (
  SELECT id, payment_voucher_id, cancelled_at,
    ROW_NUMBER() OVER (PARTITION BY payment_voucher_id ORDER BY cancelled_at DESC, id DESC) AS orden
  FROM silver.economia.payment_voucher_cancellation
)
SELECT v.*,
  v.voucher_status_type_id <=> 3 AS es_anulado,
  CASE WHEN v.voucher_status_type_id = 3 THEN COALESCE(a.cancelled_at, v.updated_at) END AS anulado_en,
  CASE
    WHEN v.voucher_status_type_id = 3 AND a.cancelled_at IS NOT NULL THEN 'registro_anulacion'
    WHEN v.voucher_status_type_id = 3 AND v.updated_at IS NOT NULL THEN 'actualizacion_comprobante'
  END AS fuente_anulacion,
  COALESCE(
    COALESCE(v.is_active, true)
      AND v.voucher_status_type_id <> 3
      AND v.payment_modality_type_id <> 2,
    false
  ) AS es_comprobante_elegible_citas
FROM silver.economia.payment_voucher AS v
LEFT JOIN anulaciones AS a ON a.payment_voucher_id = v.id AND a.orden = 1;

CREATE OR REFRESH MATERIALIZED VIEW gold.economia.fact_movimientos_caja (
  movimiento_id                 STRING                                                 COMMENT 'Clave del movimiento: tipo y número',
  tipo_movimiento               STRING                                                 COMMENT 'cobro_comprobante, cobro_cuota, anulacion, egreso, ingreso o devolucion',
  cuenta_id                     INT                                                    COMMENT 'Cuenta de cobro del paciente. Une con cuenta_id de atenciones',
  comprobante_id                INT                                                    COMMENT 'Comprobante de pago',
  cuota_id                      INT                                                    COMMENT 'Cuota del plan de pagos (solo cobro_cuota)',
  egreso_id                     INT                                                    COMMENT 'Ingreso o egreso de caja (solo egreso e ingreso)',
  sede_id                       INT                                                    COMMENT 'Sede de la caja según la versión vigente en el movimiento. Vacía cuando no hay versión observada: para sedes use sede_reporte_id',
  sede_reporte_id               INT                                                    COMMENT 'Sede de la caja que usan el Arqueo y el Balance. Columna para agrupar la recaudación por sede. Une con dim_sede',
  sede_observada_desde          TIMESTAMP                                              COMMENT 'Inicio de la versión de la caja usada para sede_id',
  sede_observada_hasta          TIMESTAMP                                              COMMENT 'Fin de la versión de la caja usada para sede_id',
  caja_id                       INT                                                    COMMENT 'Caja registradora',
  sesion_caja_id                INT                                                    COMMENT 'Apertura de caja (sesión del cajero)',
  cajero_id                     STRING                                                 COMMENT 'Usuario que registró el movimiento. Une con dim_profesional.profesional_id',
  comisionista_id               STRING                                                 COMMENT 'Comisionista del egreso',
  farmacia_id                   INT                                                    COMMENT 'Farmacia del comprobante, si es de farmacia',
  origen_comprobante_id         SMALLINT                                               COMMENT 'Origen del comprobante. 2 es farmacia',
  estado_comprobante_id         INT                                                    COMMENT 'Estado del comprobante. 3 es anulado',
  tipo_comprobante_id           INT                                                    COMMENT 'Tipo de comprobante',
  tipo_comprobante              STRING                                                 COMMENT 'Nombre del tipo: Boleta, Factura, Ticket o Nota de crédito',
  referencia_documento          STRING                                                 COMMENT 'Número visible del comprobante, cuota o nota',
  fecha_operativa               DATE                                                   COMMENT 'Día de Lima del movimiento. Fecha para recaudación, egresos y neto de caja',
  fecha_cobro_farmacia          DATE                                                   COMMENT 'Día de cobranza que usa Ventas del Día de farmacia',
  fecha_anulacion               DATE                                                   COMMENT 'Día de Lima de la anulación',
  fecha_emision                 DATE                                                   COMMENT 'Fecha de emisión del comprobante. No es la fecha del cobro',
  fecha_pago                    DATE                                                   COMMENT 'Fecha de pago registrada de la cuota',
  creado_en                     TIMESTAMP                                              COMMENT 'Instante UTC de creación del registro',
  actualizado_en                TIMESTAMP                                              COMMENT 'Instante UTC de la última actualización',
  operacion_en                  TIMESTAMP                                              COMMENT 'Instante UTC de la operación de caja',
  cobro_farmacia_en             TIMESTAMP                                              COMMENT 'Instante UTC del cobro para farmacia',
  anulado_en                    TIMESTAMP                                              COMMENT 'Instante UTC de la anulación',
  fuente_anulacion              STRING                                                 COMMENT 'De dónde sale la fecha de anulación',
  es_movimiento_arqueo          BOOLEAN                                                COMMENT 'Entra en el Arqueo de caja. Filtro para recaudación, anulaciones y egresos',
  es_cuota_pagada_farmacia      BOOLEAN                                                COMMENT 'Cuota pagada que cuenta en Ventas del Día',
  es_comprobante_elegible_citas BOOLEAN                                                COMMENT 'Comprobante que cuenta en el reporte Citas por Especialidad',
  tiene_pago_activo_sin_cuota   BOOLEAN                                                COMMENT 'El comprobante tiene pagos activos fuera de cuotas',
  importe_documento             DECIMAL(22,6)                                          COMMENT 'Total del comprobante o la cuota en soles. No es lo cobrado: use importe_cobrado',
  importe_original              DECIMAL(22,6)                                          COMMENT 'Total antes del descuento',
  importe_descuento             DECIMAL(22,6)                                          COMMENT 'Descuento del comprobante',
  importe_cuota                 DECIMAL(10,2)                                          COMMENT 'Monto de la cuota',
  importe_cuenta_citas          DECIMAL(24,6)                                          COMMENT 'Monto que muestra Citas por Especialidad para la cuenta',
  importe_pago_activo_sin_cuota DECIMAL(32,6)                                          COMMENT 'Pagos activos del comprobante sin cuotas',
  importe_cobrado               DECIMAL(32,6)                                          COMMENT 'Soles cobrados en caja: 0 en anulaciones y egresos. Recaudación = suma de esta columna',
  importe_anulado               DECIMAL(32,6)                                          COMMENT 'Soles de comprobantes anulados. Ya no están en importe_cobrado',
  importe_egreso                DECIMAL(32,6)                                          COMMENT 'Soles que salieron de caja. Neto de caja = importe_cobrado menos importe_egreso',
  importe_ingreso               DECIMAL(32,6)                                          COMMENT 'Soles que entraron a caja sin comprobante',
  importe_devolucion            DECIMAL(32,6)                                          COMMENT 'Soles devueltos por notas de crédito',
  medios_pago                   ARRAY<STRUCT<medio_pago_id:INT,importe:DECIMAL(32,6)>> COMMENT 'Importe por medio de pago (efectivo, tarjeta...)'
)
COMMENT 'Un registro por comprobante, cuota cobrada, ingreso o egreso de caja activo y nota de crédito. Conserva el corte de Arqueo y las reglas de Citas y Farmacia.'
-- Montos: solo los roles que ven caja y farmacia (gold.seguridad.filtro_montos).
WITH ROW FILTER gold.seguridad.filtro_montos ON ()
AS
WITH pagos_por_medio AS (
  SELECT payment_voucher_id, installment_id, payment_type_id,
    SUM(amount) AS importe,
    SUM(amount) FILTER (WHERE is_active) AS importe_activo,
    COUNT_IF(is_active) AS lineas_activas
  FROM silver.economia.payment_voucher_payment
  GROUP BY payment_voucher_id, installment_id, payment_type_id
), pagos_comprobante AS (
  SELECT payment_voucher_id,
    SUM(importe_activo) AS importe_activo,
    SUM(importe) AS importe,
    SUM(lineas_activas) > 0 AS tiene_pago_activo,
    SORT_ARRAY(COLLECT_LIST(named_struct('medio_pago_id', payment_type_id, 'importe', importe))) AS medios,
    SORT_ARRAY(COLLECT_LIST(named_struct('medio_pago_id', payment_type_id, 'importe', importe_activo))
      FILTER (WHERE lineas_activas > 0)) AS medios_activos
  FROM pagos_por_medio
  WHERE installment_id IS NULL
  GROUP BY payment_voucher_id
), pagos_cuota AS (
  SELECT payment_voucher_id, installment_id,
    SORT_ARRAY(COLLECT_LIST(named_struct('medio_pago_id', payment_type_id, 'importe', importe_activo))) AS medios
  FROM pagos_por_medio
  WHERE installment_id IS NOT NULL AND lineas_activas > 0
  GROUP BY payment_voucher_id, installment_id
), cuotas AS (
  SELECT i.*,
    i.payment_date IS NOT NULL AS es_cuota_arqueo,
    COALESCE(i.payment_status_type_id = 2 AND i.is_active, false) AS es_cuota_pagada_farmacia,
    COALESCE(i.updated_at, to_utc_timestamp(CAST(i.payment_date AS TIMESTAMP), 'America/Lima'), i.created_at)
      AS cobro_farmacia_en
  FROM silver.economia.payment_plan_installments AS i
), cuotas_citas AS (
  -- El plan existe aunque todas sus cuotas estén pendientes o inactivas.
  SELECT payment_voucher_id,
    COALESCE(SUM(installment_amount) FILTER (WHERE es_cuota_arqueo AND COALESCE(is_active, true)), 0)
      AS importe_pagado
  FROM cuotas
  GROUP BY payment_voucher_id
), movimientos AS (
  SELECT
    CONCAT(CASE WHEN v.es_anulado THEN 'anulacion:' ELSE 'cobro_comprobante:' END, v.id) AS movimiento_id,
    CASE WHEN v.es_anulado THEN 'anulacion' ELSE 'cobro_comprobante' END AS tipo_movimiento,
    v.account_number AS cuenta_id,
    v.id AS comprobante_id,
    CAST(NULL AS INT) AS cuota_id,
    CAST(NULL AS INT) AS egreso_id,
    v.cash_register_id AS caja_id,
    v.cash_register_management_id AS sesion_caja_id,
    v.created_by AS cajero_id,
    CAST(NULL AS STRING) AS comisionista_id,
    v.pharmacy_id AS farmacia_id,
    v.voucher_origin_type_id AS origen_comprobante_id,
    v.voucher_status_type_id AS estado_comprobante_id,
    v.voucher_type_id AS tipo_comprobante_id,
    t.name AS tipo_comprobante,
    v.voucher_code AS referencia_documento,
    v.issue_date AS fecha_emision,
    CAST(NULL AS DATE) AS fecha_pago,
    v.created_at AS creado_en,
    v.updated_at AS actualizado_en,
    v.created_at AS operacion_en,
    CASE WHEN NOT v.es_anulado THEN v.created_at END AS cobro_farmacia_en,
    v.anulado_en,
    v.fuente_anulacion,
    v.issue_date IS NOT NULL AS es_movimiento_arqueo,
    false AS es_cuota_pagada_farmacia,
    v.es_comprobante_elegible_citas,
    COALESCE(p.tiene_pago_activo, false) AS tiene_pago_activo_sin_cuota,
    COALESCE(p.importe_activo, 0) AS importe_pago_activo_sin_cuota,
    CASE WHEN v.es_comprobante_elegible_citas THEN
      CASE WHEN c.payment_voucher_id IS NOT NULL THEN c.importe_pagado ELSE v.total END
    END AS importe_cuenta_citas,
    v.total AS importe_documento,
    v.original_total AS importe_original,
    v.discount AS importe_descuento,
    CAST(NULL AS DECIMAL(10,2)) AS importe_cuota,
    CASE WHEN v.issue_date IS NOT NULL AND NOT v.es_anulado THEN COALESCE(p.importe_activo, 0)
      ELSE 0 END AS importe_cobrado,
    CASE WHEN v.es_anulado THEN COALESCE(p.importe, 0) ELSE 0 END AS importe_anulado,
    CAST(0 AS DECIMAL(10,2)) AS importe_egreso,
    CAST(0 AS DECIMAL(10,2)) AS importe_ingreso,
    CAST(0 AS DECIMAL(10,2)) AS importe_devolucion,
    CASE WHEN v.es_anulado THEN COALESCE(p.medios, array()) ELSE COALESCE(p.medios_activos, array()) END AS medios_pago
  FROM economia_comprobantes AS v
  LEFT JOIN pagos_comprobante AS p ON p.payment_voucher_id = v.id
  LEFT JOIN cuotas_citas AS c ON c.payment_voucher_id = v.id
  LEFT JOIN silver.economia.voucher_type AS t ON t.id = v.voucher_type_id
  WHERE v.issue_date IS NOT NULL OR v.es_anulado OR v.es_comprobante_elegible_citas
    OR (
      v.voucher_origin_type_id = 2 AND v.voucher_status_type_id <> 3
        AND COALESCE(p.tiene_pago_activo, false)
    )

  UNION ALL

  SELECT
    CONCAT('cobro_cuota:', i.id),
    'cobro_cuota',
    v.account_number,
    i.payment_voucher_id,
    i.id,
    CAST(NULL AS INT),
    i.cash_register_id,
    i.cash_register_management_id,
    i.updated_by,
    CAST(NULL AS STRING),
    v.pharmacy_id,
    v.voucher_origin_type_id,
    v.voucher_status_type_id,
    4,
    'Ticket',
    i.voucher_code,
    v.issue_date,
    i.payment_date,
    i.created_at,
    i.updated_at,
    i.updated_at,
    i.cobro_farmacia_en,
    v.anulado_en,
    v.fuente_anulacion,
    i.es_cuota_arqueo,
    i.es_cuota_pagada_farmacia,
    false,
    false,
    0,
    NULL,
    i.installment_amount,
    i.installment_amount,
    0,
    i.installment_amount,
    CASE WHEN i.es_cuota_arqueo THEN COALESCE(i.installment_amount, 0) ELSE 0 END,
    0,
    0,
    0,
    0,
    -- Las cuotas antiguas pueden tener solo el medio de pago de la cabecera.
    COALESCE(p.medios, array(named_struct(
      'medio_pago_id', CASE WHEN i.payment_type_id BETWEEN 1 AND 4 THEN i.payment_type_id END,
      'importe', CAST(COALESCE(i.installment_amount, 0) AS DECIMAL(32,6))
    )))
  FROM cuotas AS i
  LEFT JOIN economia_comprobantes AS v ON v.id = i.payment_voucher_id
  LEFT JOIN pagos_cuota AS p ON p.installment_id = i.id AND p.payment_voucher_id = i.payment_voucher_id
  WHERE i.es_cuota_arqueo OR i.es_cuota_pagada_farmacia

  UNION ALL

  SELECT
    CONCAT('egreso:', e.id),
    'egreso',
    NULL,
    NULL,
    NULL,
    e.id,
    e.cash_register_id,
    e.cash_register_management_id,
    e.created_by,
    e.commission_agent_id,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    e.created_at,
    e.updated_at,
    e.created_at,
    NULL,
    NULL,
    NULL,
    true,
    false,
    false,
    false,
    0,
    NULL,
    e.total,
    NULL,
    NULL,
    NULL,
    0,
    0,
    e.total,
    0,
    0,
    array()
  FROM silver.economia.cash_in_out AS e
  -- SGH registra ingresos (tipo 1) y egresos (tipo 2) de caja en la misma tabla.
  WHERE e.is_active AND e.in_out_type_id = 2

  UNION ALL

  -- Ingresos de caja: suman en el cuadre del Arqueo.
  SELECT
    CONCAT('ingreso:', e.id), 'ingreso', NULL, NULL, NULL, e.id,
    e.cash_register_id, e.cash_register_management_id, e.created_by, e.commission_agent_id,
    NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
    e.created_at, e.updated_at, e.created_at, NULL, NULL, NULL,
    true, false, false, false, 0, NULL,
    e.total, NULL, NULL, NULL,
    0, 0, 0, e.total, 0,
    array()
  FROM silver.economia.cash_in_out AS e
  WHERE e.is_active AND e.in_out_type_id = 1

  UNION ALL

  -- Notas de crédito: el importe entregado al cliente resta en el cuadre del Arqueo.
  SELECT
    CONCAT('devolucion:', n.id), 'devolucion', v.account_number, n.payment_voucher_id, NULL, NULL,
    n.cash_register_id, n.cash_register_management_id, n.created_by, NULL,
    v.pharmacy_id, v.voucher_origin_type_id, v.voucher_status_type_id, n.voucher_type_id,
    'Nota de crédito', n.credit_note_code, CAST(from_utc_timestamp(n.created_at, 'America/Lima') AS DATE), NULL,
    n.created_at, n.created_at, n.created_at, NULL, NULL, NULL,
    true, false, false, false, 0, NULL,
    n.total, NULL, n.discount, NULL,
    0, 0, 0, 0, COALESCE(n.delivered_amount, 0),
    array(named_struct('medio_pago_id', n.payment_type_id,
                       'importe', CAST(COALESCE(n.delivered_amount, 0) AS DECIMAL(32,6))))
  FROM silver.economia.credit_note AS n
  LEFT JOIN silver.economia.payment_voucher AS v ON v.id = n.payment_voucher_id
  WHERE n.is_active
)
SELECT m.movimiento_id, m.tipo_movimiento, m.cuenta_id, m.comprobante_id, m.cuota_id, m.egreso_id,
  historica.branch_id AS sede_id, actual.branch_id AS sede_reporte_id,
  historica.__START_AT.snapshot_at AS sede_observada_desde, historica.__END_AT.snapshot_at AS sede_observada_hasta,
  m.caja_id, m.sesion_caja_id, m.cajero_id, m.comisionista_id, m.farmacia_id, m.origen_comprobante_id,
  m.estado_comprobante_id, m.tipo_comprobante_id, m.tipo_comprobante, m.referencia_documento,
  CAST(from_utc_timestamp(m.operacion_en, 'America/Lima') AS DATE) AS fecha_operativa,
  CAST(from_utc_timestamp(m.cobro_farmacia_en, 'America/Lima') AS DATE) AS fecha_cobro_farmacia,
  CAST(from_utc_timestamp(m.anulado_en, 'America/Lima') AS DATE) AS fecha_anulacion,
  m.fecha_emision, m.fecha_pago, m.creado_en, m.actualizado_en, m.operacion_en,
  m.cobro_farmacia_en, m.anulado_en, m.fuente_anulacion, m.es_movimiento_arqueo, m.es_cuota_pagada_farmacia,
  m.es_comprobante_elegible_citas, m.tiene_pago_activo_sin_cuota,
  m.importe_documento, m.importe_original, m.importe_descuento, m.importe_cuota,
  m.importe_cuenta_citas, CAST(m.importe_pago_activo_sin_cuota AS DECIMAL(32,6)) AS importe_pago_activo_sin_cuota,
  CAST(m.importe_cobrado AS DECIMAL(32,6)) AS importe_cobrado,
  CAST(m.importe_anulado AS DECIMAL(32,6)) AS importe_anulado,
  CAST(m.importe_egreso AS DECIMAL(32,6)) AS importe_egreso,
  CAST(m.importe_ingreso AS DECIMAL(32,6)) AS importe_ingreso,
  CAST(m.importe_devolucion AS DECIMAL(32,6)) AS importe_devolucion,
  m.medios_pago
FROM movimientos AS m
LEFT JOIN silver.economia.cash_register AS historica
  ON historica.id = m.caja_id
  AND historica.__START_AT.snapshot_at <= m.operacion_en
  AND (historica.__END_AT IS NULL OR m.operacion_en < historica.__END_AT.snapshot_at)
LEFT JOIN silver.economia.cash_register AS actual
  ON actual.id = m.caja_id AND actual.__END_AT IS NULL;

CREATE OR REFRESH MATERIALIZED VIEW gold.economia.cuotas_corte (
  cuota_id              INT           COMMENT 'Identificador de la cuota',
  comprobante_id        INT           COMMENT 'Comprobante del plan de pagos',
  cuenta_id             INT           COMMENT 'Cuenta de cobro',
  caja_id               INT           COMMENT 'Caja de la cuota',
  sede_id               INT           COMMENT 'Sede de la caja en esa fecha de corte. Une con dim_sede',
  sede_observada_desde  TIMESTAMP     COMMENT 'Inicio de la versión de la caja',
  sede_observada_hasta  TIMESTAMP     COMMENT 'Fin de la versión de la caja',
  fecha_corte           DATE          COMMENT 'Día del corte. Para saldos use una sola fecha: sumar varias repite cuotas',
  fecha_creacion        DATE          COMMENT 'Día de Lima en que se creó la cuota',
  fecha_vencimiento     DATE          COMMENT 'Vencimiento de la cuota',
  fecha_pago            DATE          COMMENT 'Fecha de pago registrada',
  fecha_anulacion       DATE          COMMENT 'Día de la anulación del comprobante',
  anulado_en            TIMESTAMP     COMMENT 'Instante UTC de la anulación',
  fuente_anulacion      STRING        COMMENT 'De dónde sale la fecha de anulación',
  numero_cuota          INT           COMMENT 'Número de la cuota en el plan',
  estado_cuota_id       INT           COMMENT 'Estado actual de la cuota en SGH',
  estado_corte          STRING        COMMENT 'Estado al corte: por_vencer, vencida, pagada, anulada, inactiva u otro caso',
  importe_cuota         DECIMAL(10,2) COMMENT 'Monto de la cuota en soles',
  saldo_pendiente       DECIMAL(12,2) COMMENT 'Saldo pendiente al corte',
  saldo_por_vencer      DECIMAL(12,2) COMMENT 'Saldo pendiente aún no vencido',
  saldo_vencido         DECIMAL(12,2) COMMENT 'Saldo pendiente vencido',
  cuota_observada_en    TIMESTAMP     COMMENT 'Instante de la última observación de la cuota',
  economia_observada_en TIMESTAMP     COMMENT 'Última observación de Economía en Silver'
)
COMMENT 'Una cuota por fecha de corte. Saldo reconstruido con el estado vigente de Silver y las fechas registradas.'
-- Montos: solo los roles que ven caja y farmacia (gold.seguridad.filtro_montos).
WITH ROW FILTER gold.seguridad.filtro_montos ON ()
AS
WITH ultima_observacion AS (
  SELECT GREATEST(
    (SELECT MAX(snapshot_at) FROM silver.economia.payment_plan_installments),
    (SELECT MAX(snapshot_at) FROM silver.economia.cash_register),
    (SELECT MAX(snapshot_at) FROM economia_comprobantes)
  ) AS economia_observada_en
), base AS (
  SELECT i.id AS cuota_id, i.payment_voucher_id AS comprobante_id,
    v.id IS NOT NULL AS tiene_comprobante, v.account_number AS cuenta_id,
    COALESCE(v.cash_register_id, i.cash_register_id) AS caja_id,
    i.installment_number AS numero_cuota, i.installment_amount AS importe_cuota,
    CAST(from_utc_timestamp(i.created_at, 'America/Lima') AS DATE) AS fecha_creacion,
    i.due_date AS fecha_vencimiento, i.payment_date AS fecha_pago, i.payment_status_type_id AS estado_cuota_id,
    i.is_active AS cuota_activa, i.updated_at AS cuota_actualizada_en,
    i.snapshot_at AS cuota_observada_en,
    CAST(from_utc_timestamp(i.snapshot_at, 'America/Lima') AS DATE) AS fecha_observacion_cuota,
    v.es_anulado AS comprobante_anulado, v.anulado_en,
    CAST(from_utc_timestamp(v.anulado_en, 'America/Lima') AS DATE) AS fecha_anulacion,
    v.fuente_anulacion,
    u.economia_observada_en
  FROM silver.economia.payment_plan_installments AS i
  LEFT JOIN economia_comprobantes AS v ON v.id = i.payment_voucher_id
  CROSS JOIN ultima_observacion AS u
), cortes AS (
  SELECT b.*, d.fecha AS fecha_corte,
    to_utc_timestamp(CAST(date_add(d.fecha, 1) AS TIMESTAMP), 'America/Lima') AS fin_corte_exclusivo,
    CASE
      WHEN NOT b.tiene_comprobante THEN 'sin_comprobante'
      WHEN b.comprobante_anulado AND b.anulado_en IS NULL THEN 'anulacion_sin_fecha'
      WHEN b.comprobante_anulado AND b.fecha_anulacion <= d.fecha THEN 'anulada'
      -- Si comprobante y cuota cambiaron juntos al anular, la baja tiene una fecha conocida.
      WHEN b.cuota_activa = false
        AND NOT (b.comprobante_anulado AND b.cuota_actualizada_en <=> b.anulado_en)
        THEN CASE WHEN d.fecha >= b.fecha_observacion_cuota THEN 'inactiva' ELSE 'actividad_no_observada' END
      WHEN b.fecha_pago <= d.fecha THEN 'pagada'
      WHEN b.estado_cuota_id = 2 AND b.fecha_pago IS NULL
        THEN CASE WHEN d.fecha >= b.fecha_observacion_cuota THEN 'pagada_sin_fecha' ELSE 'pago_no_observado' END
      WHEN b.fecha_vencimiento IS NULL THEN 'sin_vencimiento'
      WHEN b.fecha_vencimiento < d.fecha THEN 'vencida'
      ELSE 'por_vencer'
    END AS estado_corte
  FROM base AS b
  JOIN gold.configuracion.dim_fecha AS d ON d.fecha >= b.fecha_creacion
    AND d.fecha <= CAST(from_utc_timestamp(b.economia_observada_en, 'America/Lima') AS DATE)
), saldos AS (
  SELECT *,
    CASE
      WHEN estado_corte IN ('por_vencer', 'vencida', 'sin_vencimiento') THEN importe_cuota
      WHEN estado_corte IN ('pagada', 'pagada_sin_fecha', 'anulada', 'inactiva') THEN 0
    END AS saldo_pendiente
  FROM cortes
)
SELECT s.cuota_id, s.comprobante_id, s.cuenta_id, s.caja_id, caja.branch_id AS sede_id,
  caja.__START_AT.snapshot_at AS sede_observada_desde, caja.__END_AT.snapshot_at AS sede_observada_hasta,
  s.fecha_corte, s.fecha_creacion, s.fecha_vencimiento, s.fecha_pago, s.fecha_anulacion, s.anulado_en,
  s.fuente_anulacion, s.numero_cuota, s.estado_cuota_id, s.estado_corte, s.importe_cuota,
  s.saldo_pendiente,
  CASE WHEN s.estado_corte = 'por_vencer' THEN s.saldo_pendiente
    WHEN s.saldo_pendiente IS NOT NULL THEN 0 END AS saldo_por_vencer,
  CASE WHEN s.estado_corte = 'vencida' THEN s.saldo_pendiente
    WHEN s.saldo_pendiente IS NOT NULL THEN 0 END AS saldo_vencido,
  s.cuota_observada_en, s.economia_observada_en
FROM saldos AS s
LEFT JOIN silver.economia.cash_register AS caja ON caja.id = s.caja_id
  AND caja.__START_AT.snapshot_at < s.fin_corte_exclusivo
  AND (caja.__END_AT IS NULL OR s.fin_corte_exclusivo <= caja.__END_AT.snapshot_at);

-- Para consumo: los dashboards no leen Silver. El comprador lleva máscara según el rol (gold.seguridad).
CREATE OR REFRESH MATERIALIZED VIEW gold.economia.dim_comprobante (
  comprobante_id INT COMMENT 'Identificador del comprobante',
  comprador      STRING COMMENT 'Paciente o comprador externo. Iniciales u oculto según el rol' MASK gold.seguridad.mascara_nombre_completo,
  sub_total      DECIMAL(22,6) COMMENT 'Subtotal en soles',
  total          DECIMAL(22,6) COMMENT 'Total en soles'
)
COMMENT 'Una fila por comprobante con su comprador (paciente o externo) y sus importes'
-- Montos: solo los roles que ven caja y farmacia (gold.seguridad.filtro_montos).
WITH ROW FILTER gold.seguridad.filtro_montos ON ()
AS
SELECT v.id AS comprobante_id,
       COALESCE(NULLIF(v.patient_or_buyer_full_name, ''), NULLIF(v.external_buyer_full_name, '')) AS comprador,
       v.sub_total, v.total
FROM silver.economia.payment_voucher AS v;

CREATE OR REFRESH MATERIALIZED VIEW gold.economia.conceptos_caja (
  detalle_id        INT           COMMENT 'Línea del ingreso o egreso',
  ingreso_egreso_id INT           COMMENT 'Ingreso o egreso. Une con egreso_id de fact_movimientos_caja',
  concepto          STRING        COMMENT 'Concepto de la línea',
  importe           DECIMAL(10,2) COMMENT 'Importe de la línea en soles'
)
COMMENT 'Una fila por línea activa de ingreso o egreso de caja con su concepto e importe'
-- Montos: solo los roles que ven caja y farmacia (gold.seguridad.filtro_montos).
WITH ROW FILTER gold.seguridad.filtro_montos ON ()
AS
SELECT d.id AS detalle_id, d.cash_in_out_id AS ingreso_egreso_id, c.name AS concepto, d.total AS importe
FROM silver.economia.cash_in_out_detail AS d
LEFT JOIN silver.economia.cash_in_out_concept AS c ON c.id = d.concept_id
WHERE COALESCE(d.is_active, true);
