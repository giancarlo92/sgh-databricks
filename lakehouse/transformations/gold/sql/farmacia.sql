-- La sesión de Gold usa UTC. Las fechas de negocio corresponden a America/Lima.

-- Versiones de cada almacén para buscar la vigente en una fecha. Silver empezó a guardar su historial (SCD 2) el
-- 25/11/2026, después de casi todas las ventas y movimientos: la primera versión observada de cada almacén vale
-- también hacia atrás (valido_desde vacío). Sin esto, la sede y el almacén de la otra punta quedaban vacíos.
CREATE TEMPORARY VIEW farmacia_almacen_versiones AS
SELECT
  id,
  branch_id,
  name,
  __START_AT AS inicio,
  CASE WHEN __START_AT = MIN(__START_AT) OVER (PARTITION BY id) THEN NULL ELSE __START_AT END AS valido_desde,
  __END_AT AS valido_hasta
FROM silver.farmacia.pharmacy_warehouse;

CREATE OR REFRESH MATERIALIZED VIEW gold.farmacia.fact_venta_farmacia (
  venta_id              INT           COMMENT 'Identificador de la venta',
  farmacia_id           INT           COMMENT 'Farmacia o almacén que vendió',
  sede_id               INT           COMMENT 'Sede del almacén vigente en la venta; antes del 25/11/2026, la de su primera versión observada. Une con dim_sede. Para agrupar por la sede de hoy use sede_id_actual',
  almacen               STRING        COMMENT 'Nombre del almacén vigente en la venta',
  almacen_vigente_desde TIMESTAMP     COMMENT 'Inicio observado de esa versión del almacén',
  sede_id_actual        INT           COMMENT 'Sede actual del almacén. Es la sede para las ventas por sede. Une con dim_sede',
  almacen_actual        STRING        COMMENT 'Nombre actual del almacén',
  afiliacion_id         INT           COMMENT 'Paciente comprador, si lo hay',
  cuenta_id             INT           COMMENT 'Cuenta de cobro',
  prescriptor_id        STRING        COMMENT 'Médico que recetó. Une con dim_profesional',
  vendedor_id           STRING        COMMENT 'Usuario que registró la venta. Une con dim_profesional',
  codigo_venta          STRING        COMMENT 'Código visible de la venta',
  preventa_id           INT           COMMENT 'Preventa de origen',
  codigo_preventa       STRING        COMMENT 'Código de la preventa',
  comprobante_id        INT           COMMENT 'Comprobante de la venta',
  movimiento_id         INT           COMMENT 'Movimiento de almacén de la venta',
  tipo_venta_id         SMALLINT      COMMENT 'Tipo de venta',
  tipo_receta_id        SMALLINT      COMMENT 'Tipo de receta',
  plan_producto_id      INT           COMMENT 'Plan de producto aplicado',
  estado_venta_id       SMALLINT      COMMENT 'Estado de la venta. 1 es completada',
  estado_venta          STRING        COMMENT 'Nombre del estado de la venta',
  es_completada         BOOLEAN       COMMENT 'Venta completada. Las ventas, importes y ticket medio solo cuentan completadas',
  fecha_receta          DATE          COMMENT 'Fecha de la receta',
  venta_en              TIMESTAMP     COMMENT 'Instante UTC de la venta',
  fecha_operativa       DATE          COMMENT 'Día de Lima de la venta. Fecha para las ventas de farmacia',
  importe_venta         DECIMAL(22,6) COMMENT 'Total de la venta en soles'
)
COMMENT 'Una fila por venta de farmacia con el último estado observado'
-- Montos: solo los roles que ven caja y farmacia (gold.seguridad.filtro_montos).
WITH ROW FILTER gold.seguridad.filtro_montos ON ()
AS
SELECT
  venta.id AS venta_id,
  venta.pharmacy_id AS farmacia_id,
  almacen.branch_id AS sede_id,
  almacen.name AS almacen,
  almacen.inicio.snapshot_at AS almacen_vigente_desde,
  almacen_actual.branch_id AS sede_id_actual,
  almacen_actual.name AS almacen_actual,
  venta.affiliation_id AS afiliacion_id,
  venta.account_number AS cuenta_id,
  venta.prescriber_id AS prescriptor_id,
  venta.created_by AS vendedor_id,
  venta.sale_code AS codigo_venta,
  venta.pre_sale_id AS preventa_id,
  preventa.pre_sale_code AS codigo_preventa,
  venta.reference_voucher_id AS comprobante_id,
  venta.reference_movement_id AS movimiento_id,
  venta.sale_type_id AS tipo_venta_id,
  venta.prescription_type_id AS tipo_receta_id,
  venta.product_plan_id AS plan_producto_id,
  venta.sale_status_id AS estado_venta_id,
  estado.name AS estado_venta,
  venta.sale_status_id = 1 AS es_completada,
  venta.prescription_date AS fecha_receta,
  venta.created_at AS venta_en,
  CAST(from_utc_timestamp(venta.created_at, 'America/Lima') AS DATE) AS fecha_operativa,
  venta.total AS importe_venta
FROM silver.farmacia.pharmacy_dispensation_sale AS venta
LEFT JOIN silver.farmacia.pharmacy_dispensation_pre_sale AS preventa
  ON preventa.id = venta.pre_sale_id
LEFT JOIN silver.farmacia.pharmacy_dispensation_sale_status AS estado
  ON estado.id = venta.sale_status_id
LEFT JOIN farmacia_almacen_versiones AS almacen
  ON almacen.id = venta.pharmacy_id
  AND (almacen.valido_desde IS NULL OR venta.created_at >= almacen.valido_desde.snapshot_at)
  AND (almacen.valido_hasta IS NULL OR venta.created_at < almacen.valido_hasta.snapshot_at)
LEFT JOIN silver.farmacia.pharmacy_warehouse AS almacen_actual
  ON almacen_actual.id = venta.pharmacy_id AND almacen_actual.__END_AT IS NULL;

CREATE OR REFRESH MATERIALIZED VIEW gold.farmacia.fact_venta_linea (
  linea_id               INT           COMMENT 'Identificador de la línea de dispensación',
  venta_id               INT           COMMENT 'Venta de la línea',
  item                   SMALLINT      COMMENT 'Número de línea en la venta',
  producto_id            INT           COMMENT 'Producto vendido. Une con dim_producto',
  codigo_producto        STRING        COMMENT 'Código del producto en su versión a la fecha de venta. Puede estar vacío',
  producto               STRING        COMMENT 'Nombre del producto en su versión a la fecha de venta. Suele estar vacío: use producto_actual',
  producto_vigente_desde TIMESTAMP     COMMENT 'Inicio de esa versión del producto',
  codigo_producto_actual STRING        COMMENT 'Código actual del producto',
  producto_actual        STRING        COMMENT 'Nombre actual del producto. Columna para mostrar el producto vendido',
  farmacia_id            INT           COMMENT 'Farmacia que vendió',
  sede_id                INT           COMMENT 'Sede del almacén vigente en la venta, la misma de fact_venta_farmacia. Une con dim_sede',
  fecha_operativa        DATE          COMMENT 'Día de Lima de la venta',
  es_completada          BOOLEAN       COMMENT 'La venta está completada. Las unidades vendidas solo cuentan completadas',
  unidades               INT           COMMENT 'Unidades dispensadas en la línea',
  precio_unitario        DECIMAL(22,6) COMMENT 'Precio unitario en soles',
  importe_linea          DECIMAL(22,6) COMMENT 'Importe de la línea en soles'
)
COMMENT 'Una fila por línea de dispensación con sus propias unidades e importes'
-- Montos: solo los roles que ven caja y farmacia (gold.seguridad.filtro_montos).
WITH ROW FILTER gold.seguridad.filtro_montos ON ()
AS
SELECT
  linea.id AS linea_id,
  linea.sale_id AS venta_id,
  linea.item,
  linea.product_id AS producto_id,
  producto.code AS codigo_producto,
  producto.name AS producto,
  producto.__START_AT.snapshot_at AS producto_vigente_desde,
  producto_actual.code AS codigo_producto_actual,
  producto_actual.name AS producto_actual,
  venta.farmacia_id,
  venta.sede_id,
  venta.fecha_operativa,
  venta.es_completada,
  linea.quantity AS unidades,
  linea.price AS precio_unitario,
  linea.total AS importe_linea
FROM silver.farmacia.pharmacy_dispensation_sale_detail AS linea
LEFT JOIN gold.farmacia.fact_venta_farmacia AS venta ON venta.venta_id = linea.sale_id
LEFT JOIN silver.farmacia.pharmacy_product AS producto
  ON producto.id = linea.product_id
  AND venta.venta_en >= producto.__START_AT.snapshot_at
  AND (producto.__END_AT IS NULL OR venta.venta_en < producto.__END_AT.snapshot_at)
LEFT JOIN silver.farmacia.pharmacy_product AS producto_actual
  ON producto_actual.id = linea.product_id AND producto_actual.__END_AT IS NULL;

CREATE OR REFRESH MATERIALIZED VIEW gold.farmacia.fact_kardex (
  movimiento_id             INT       COMMENT 'Movimiento de almacén',
  linea_id                  INT       COMMENT 'Línea del movimiento',
  almacen_id                INT       COMMENT 'Almacén afectado: destino en entradas, origen en salidas',
  sede_id                   INT       COMMENT 'Sede del almacén. Une con dim_sede',
  producto_id               INT       COMMENT 'Producto. Une con dim_producto',
  movimiento_en             TIMESTAMP COMMENT 'Instante UTC del movimiento',
  fecha_operativa           DATE      COMMENT 'Día de Lima del movimiento',
  numero_movimiento         STRING    COMMENT 'Número del movimiento',
  tipo_movimiento           STRING    COMMENT 'E entrada o S salida',
  entradas                  BIGINT    COMMENT 'Unidades que entran',
  salidas                   BIGINT    COMMENT 'Unidades que salen',
  delta_unidades            BIGINT    COMMENT 'Entradas positivas y salidas negativas. El saldo es la suma acumulada',
  tipo_documento            STRING    COMMENT 'Tipo de documento del movimiento',
  referencia_documento      STRING    COMMENT 'Número del documento',
  concepto                  STRING    COMMENT 'Concepto del movimiento',
  contraparte_almacen_id    INT       COMMENT 'Almacén de la otra punta',
  contraparte_almacen       STRING    COMMENT 'Nombre del almacén de la otra punta',
  contraparte_afiliacion_id INT       COMMENT 'Paciente de un despacho',
  lote                      STRING    COMMENT 'Lote del producto',
  fecha_vencimiento         DATE      COMMENT 'Vencimiento del lote',
  registro_sanitario        STRING    COMMENT 'Registro sanitario',
  linea_activa              BOOLEAN   COMMENT 'La línea está activa'
)
COMMENT 'Una fila por línea de movimiento activo y almacén afectado'
-- Montos: solo los roles que ven caja y farmacia (gold.seguridad.filtro_montos).
WITH ROW FILTER gold.seguridad.filtro_montos ON ()
AS
WITH movimientos AS (
  SELECT
    id, movement_number, movement_type, created_at, document_type_id, document_number, concept_type_id,
    CASE WHEN movement_type = 'E' THEN destination_id ELSE origin_id END AS almacen_id,
    CASE WHEN movement_type = 'E' THEN origin_id ELSE destination_id END AS contraparte_almacen_id
  FROM silver.farmacia.pharmacy_warehouse_movement
  WHERE is_active AND movement_type IN ('E', 'S')
), despachos AS (
  SELECT movimiento_id, CASE WHEN COUNT(*) = 1 THEN MAX(afiliacion_id) END AS afiliacion_id
  FROM gold.farmacia.fact_venta_farmacia
  WHERE movimiento_id IS NOT NULL
  GROUP BY movimiento_id
)
SELECT
  movimiento.id AS movimiento_id,
  linea.id AS linea_id,
  movimiento.almacen_id,
  almacen.branch_id AS sede_id,
  linea.pharmacy_product_id AS producto_id,
  movimiento.created_at AS movimiento_en,
  CAST(from_utc_timestamp(movimiento.created_at, 'America/Lima') AS DATE) AS fecha_operativa,
  movimiento.movement_number AS numero_movimiento,
  movimiento.movement_type AS tipo_movimiento,
  CAST(CASE WHEN movimiento.movement_type = 'E' THEN linea.quantity ELSE 0 END AS BIGINT) AS entradas,
  CAST(CASE WHEN movimiento.movement_type = 'S' THEN linea.quantity ELSE 0 END AS BIGINT) AS salidas,
  CASE WHEN movimiento.movement_type = 'E' THEN CAST(linea.quantity AS BIGINT)
    ELSE -CAST(linea.quantity AS BIGINT) END AS delta_unidades,
  documento.document_type_name AS tipo_documento,
  movimiento.document_number AS referencia_documento,
  concepto.concept_type_name AS concepto,
  movimiento.contraparte_almacen_id,
  contraparte.name AS contraparte_almacen,
  CASE WHEN movimiento.movement_type = 'S' AND movimiento.concept_type_id IN (10, 11)
    THEN despachos.afiliacion_id END AS contraparte_afiliacion_id,
  linea.lot AS lote,
  linea.expiration_date AS fecha_vencimiento,
  linea.sanitary_registry AS registro_sanitario,
  linea.is_active AS linea_activa
FROM movimientos AS movimiento
INNER JOIN silver.farmacia.pharmacy_warehouse_movement_detail AS linea
  ON linea.movement_id = movimiento.id
LEFT JOIN silver.farmacia.pharmacy_warehouse_document_type AS documento
  ON documento.document_type_id = movimiento.document_type_id
LEFT JOIN silver.farmacia.pharmacy_warehouse_concept_type AS concepto
  ON concepto.concept_type_id = movimiento.concept_type_id
LEFT JOIN farmacia_almacen_versiones AS almacen
  ON almacen.id = movimiento.almacen_id
  AND (almacen.valido_desde IS NULL OR movimiento.created_at >= almacen.valido_desde.snapshot_at)
  AND (almacen.valido_hasta IS NULL OR movimiento.created_at < almacen.valido_hasta.snapshot_at)
LEFT JOIN farmacia_almacen_versiones AS contraparte
  ON contraparte.id = movimiento.contraparte_almacen_id
  AND (contraparte.valido_desde IS NULL OR movimiento.created_at >= contraparte.valido_desde.snapshot_at)
  AND (contraparte.valido_hasta IS NULL OR movimiento.created_at < contraparte.valido_hasta.snapshot_at)
LEFT JOIN despachos ON despachos.movimiento_id = movimiento.id
WHERE movimiento.almacen_id IS NOT NULL;

CREATE OR REFRESH MATERIALIZED VIEW gold.farmacia.stock_corte (
  fecha_corte              TIMESTAMP COMMENT 'Instante UTC del corte de inventario',
  fecha_operativa          DATE      COMMENT 'Día de Lima del corte',
  lote_corte               STRING    COMMENT 'Lote de carga del corte',
  es_ultimo_corte_completo BOOLEAN   COMMENT 'Último corte completo. Filtro para el stock de hoy: sumar cortes repite unidades',
  grano                    STRING    COMMENT 'producto (total por producto) o lote (detalle por lote). No mezclar los dos al sumar',
  almacen_id               INT       COMMENT 'Almacén',
  sede_id                  INT       COMMENT 'Sede del almacén. Une con dim_sede',
  producto_id              INT       COMMENT 'Producto. Une con dim_producto',
  codigo_producto          STRING    COMMENT 'Código del producto',
  producto                 STRING    COMMENT 'Nombre del producto',
  presentacion             STRING    COMMENT 'Presentación del producto',
  producto_activo          BOOLEAN   COMMENT 'El producto está activo',
  lote                     STRING    COMMENT 'Lote (solo grano lote)',
  fecha_vencimiento        DATE      COMMENT 'Vencimiento del lote',
  unidades                 BIGINT    COMMENT 'Unidades en existencia',
  stock_minimo             INT       COMMENT 'Stock mínimo del producto (solo grano producto)',
  dias_restantes           INT       COMMENT 'Días hasta el vencimiento, 0 si ya venció (solo grano lote)',
  bajo_stock_minimo        BOOLEAN   COMMENT 'Unidades por debajo del mínimo',
  es_vencido               BOOLEAN   COMMENT 'El lote ya venció',
  nivel_riesgo             STRING    COMMENT 'Riesgo de vencimiento: critical menos de 90 días, medium 90 a 179, preventive 180 o más'
)
COMMENT 'Existencias por almacén, producto y grano en los cortes completos de inventario'
-- Montos: solo los roles que ven caja y farmacia (gold.seguridad.filtro_montos).
WITH ROW FILTER gold.seguridad.filtro_montos ON ()
AS
WITH cortes AS (
  -- El calendario incluye los cortes válidos que dejaron saldo vacío.
  SELECT
    fecha_corte,
    lote_corte,
    ROW_NUMBER() OVER (ORDER BY fecha_corte DESC, lote_corte DESC) = 1 AS es_ultimo_corte_completo
  FROM silver.farmacia.cortes_stock
  WHERE es_corte_completo
), saldos AS (
  SELECT
    saldo.fecha_corte,
    saldo.lote_corte,
    corte.es_ultimo_corte_completo,
    saldo.grano,
    saldo.pharmacy_warehouse_id AS almacen_id,
    saldo.product_id AS producto_id,
    saldo.lot AS lote,
    saldo.expiration_date AS fecha_vencimiento,
    SUM(saldo.quantity) AS unidades
  FROM silver.farmacia.stock_por_corte AS saldo
  INNER JOIN cortes AS corte ON corte.fecha_corte = saldo.fecha_corte AND corte.lote_corte = saldo.lote_corte
  GROUP BY saldo.fecha_corte, saldo.lote_corte, corte.es_ultimo_corte_completo, saldo.grano,
    saldo.pharmacy_warehouse_id, saldo.product_id, saldo.lot, saldo.expiration_date
), fechas AS (
  SELECT
    saldos.*,
    CAST(from_utc_timestamp(fecha_corte, 'America/Lima') AS DATE) AS fecha_operativa,
    named_struct('snapshot_at', fecha_corte, 'ingest_run_id', lote_corte) AS version_corte
  FROM saldos
), existencias AS (
  SELECT
    saldo.fecha_corte,
    saldo.fecha_operativa,
    saldo.lote_corte,
    saldo.es_ultimo_corte_completo,
    saldo.grano,
    saldo.almacen_id,
    almacen.branch_id AS sede_id,
    saldo.producto_id,
    producto.code AS codigo_producto,
    producto.name AS producto,
    producto.presentation AS presentacion,
    producto.is_active AS producto_activo,
    saldo.lote,
    saldo.fecha_vencimiento,
    saldo.unidades,
    CASE WHEN saldo.grano = 'producto' THEN producto.minimum_stock END AS stock_minimo,
    CASE WHEN saldo.grano = 'lote' AND saldo.fecha_vencimiento IS NOT NULL
      THEN greatest(0, datediff(saldo.fecha_vencimiento, saldo.fecha_operativa)) END AS dias_restantes
  FROM fechas AS saldo
  LEFT JOIN farmacia_almacen_versiones AS almacen
    ON almacen.id = saldo.almacen_id
    AND (almacen.valido_desde IS NULL OR saldo.version_corte >= almacen.valido_desde)
    AND (almacen.valido_hasta IS NULL OR saldo.version_corte < almacen.valido_hasta)
  LEFT JOIN silver.farmacia.pharmacy_product AS producto
    ON producto.id = saldo.producto_id
    AND saldo.version_corte >= producto.__START_AT
    AND (producto.__END_AT IS NULL OR saldo.version_corte < producto.__END_AT)
)
SELECT
  existencias.*,
  unidades < stock_minimo AS bajo_stock_minimo,
  fecha_vencimiento < fecha_operativa AS es_vencido,
  CASE
    WHEN dias_restantes < 90 THEN 'critical'
    WHEN dias_restantes < 180 THEN 'medium'
    WHEN dias_restantes >= 180 THEN 'preventive'
  END AS nivel_riesgo
FROM existencias;

CREATE OR REFRESH MATERIALIZED VIEW gold.farmacia.contratos_montura (
  contrato_id                      INT           COMMENT 'Identificador del contrato de montura',
  sede_id                          INT           COMMENT 'Sede del contrato. Une con dim_sede',
  numero_contrato                  INT           COMMENT 'Número visible del contrato',
  fecha_emision                    DATE          COMMENT 'Fecha de emisión',
  afiliacion_id                    INT           COMMENT 'Paciente (afiliación)',
  es_activo                        BOOLEAN       COMMENT 'El contrato está activo (no anulado)',
  estado                           STRING        COMMENT 'Anulado, Cobrada, Con pre-venta o Pendiente',
  importe_total                    DECIMAL(12,2) COMMENT 'Total del contrato en soles',
  importe_adelanto                 DECIMAL(12,2) COMMENT 'Adelanto pagado',
  importe_descuento                DECIMAL(12,2) COMMENT 'Descuento',
  saldo_registrado                 DECIMAL(10,2) COMMENT 'Saldo guardado en SGH',
  cantidad_preventas_cobradas      BIGINT        COMMENT 'Preventas cobradas del contrato',
  preventa_cobrada_id              INT           COMMENT 'Primera preventa cobrada',
  importe_primera_preventa_cobrada DECIMAL(22,6) COMMENT 'Importe de la primera preventa cobrada',
  varias_preventas_cobradas        BOOLEAN       COMMENT 'Más de una preventa cobrada: requiere conciliación',
  saldo_contractual                DECIMAL(14,2) COMMENT 'Total menos adelanto menos descuento',
  importe_generado                 DECIMAL(12,2) COMMENT 'Total de los contratos activos',
  importe_pagado                   DECIMAL(22,6) COMMENT 'Pagado mediante la preventa cobrada'
)
COMMENT 'Una fila por contrato con su saldo contractual y el cobro observado de su preventa'
-- Montos: solo los roles que ven caja y farmacia (gold.seguridad.filtro_montos).
WITH ROW FILTER gold.seguridad.filtro_montos ON ()
AS
WITH preventas AS (
  SELECT
    frame_contract_id AS contrato_id,
    COUNT_IF(pre_sale_status_id = 1) AS preventas_pendientes,
    COUNT_IF(pre_sale_status_id = 2) AS preventas_cobradas,
    MIN(named_struct('creada_en', created_at, 'preventa_id', id, 'importe', total))
      FILTER (WHERE pre_sale_status_id = 2) AS primera_cobrada
  FROM silver.farmacia.pharmacy_dispensation_pre_sale
  WHERE frame_contract_id IS NOT NULL
  GROUP BY frame_contract_id
), contratos AS (
  SELECT
    contrato.id AS contrato_id,
    contrato.branch_id AS sede_id,
    contrato.contract_number AS numero_contrato,
    contrato.issue_date AS fecha_emision,
    contrato.affiliation_id AS afiliacion_id,
    COALESCE(contrato.is_active, FALSE) AS es_activo,
    CASE
      WHEN NOT COALESCE(contrato.is_active, FALSE) THEN 'Anulado'
      WHEN preventa.preventas_cobradas > 0 THEN 'Cobrada'
      WHEN preventa.preventas_pendientes > 0 THEN 'Con pre-venta'
      ELSE 'Pendiente'
    END AS estado,
    COALESCE(contrato.total, 0) AS importe_total,
    COALESCE(contrato.advance_payment, 0) AS importe_adelanto,
    COALESCE(contrato.discount, 0) AS importe_descuento,
    contrato.balance AS saldo_registrado,
    COALESCE(preventa.preventas_cobradas, 0) AS cantidad_preventas_cobradas,
    preventa.primera_cobrada.preventa_id AS preventa_cobrada_id,
    preventa.primera_cobrada.importe AS importe_primera_preventa_cobrada,
    COALESCE(preventa.preventas_cobradas, 0) > 1 AS varias_preventas_cobradas
  FROM silver.farmacia.frame_contract AS contrato
  LEFT JOIN preventas AS preventa ON preventa.contrato_id = contrato.id
)
SELECT
  contratos.*,
  importe_total - importe_adelanto - importe_descuento AS saldo_contractual,
  CASE WHEN es_activo THEN importe_total ELSE 0 END AS importe_generado,
  CASE
    WHEN NOT es_activo THEN 0
    WHEN NOT varias_preventas_cobradas THEN COALESCE(importe_primera_preventa_cobrada, 0)
  END AS importe_pagado
FROM contratos;

-- Catálogos para consumo: los dashboards no leen Silver.
CREATE OR REFRESH MATERIALIZED VIEW gold.farmacia.dim_producto (
  producto_id      INT           COMMENT 'Identificador del producto. Une con producto_id de farmacia y recetas',
  codigo_producto  STRING        COMMENT 'Código del producto',
  nombre_producto  STRING        COMMENT 'Nombre actual del producto',
  nombre_comercial STRING        COMMENT 'Nombre comercial',
  tipo_producto    STRING        COMMENT 'Medicamento, Insumo o Equipo Médico',
  precio_compra    DECIMAL(22,6) COMMENT 'Precio de compra en soles',
  stock_minimo     INT           COMMENT 'Stock mínimo',
  producto_activo  BOOLEAN       COMMENT 'El producto está activo'
)
COMMENT 'Una fila por producto de farmacia con su versión vigente, tipo (Medicamento, Insumo o Equipo Médico) y precio de compra'
AS
SELECT p.id AS producto_id, p.code AS codigo_producto, p.name AS nombre_producto,
       p.commercial_name AS nombre_comercial, t.product_type_name AS tipo_producto,
       p.purchase_price AS precio_compra, p.minimum_stock AS stock_minimo, p.is_active AS producto_activo
FROM silver.farmacia.pharmacy_product AS p
LEFT JOIN silver.farmacia.pharmacy_product_type AS t ON t.product_type_id = p.product_type_id
WHERE p.__END_AT IS NULL;

CREATE OR REFRESH MATERIALIZED VIEW gold.farmacia.dim_almacen (
  almacen_id INT     COMMENT 'Identificador del almacén o farmacia',
  almacen    STRING  COMMENT 'Nombre del almacén',
  sede_id    INT     COMMENT 'Sede del almacén. Une con dim_sede',
  activo     BOOLEAN COMMENT 'El almacén está activo'
)
COMMENT 'Una fila por almacén o farmacia con su versión vigente'
AS
SELECT w.id AS almacen_id, w.name AS almacen, w.branch_id AS sede_id, w.is_active AS activo
FROM silver.farmacia.pharmacy_warehouse AS w
WHERE w.__END_AT IS NULL;
