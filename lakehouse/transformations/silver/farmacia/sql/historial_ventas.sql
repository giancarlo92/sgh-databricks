CREATE OR REPLACE TABLE silver.farmacia.historial_ventas
USING DELTA
COMMENT 'Cambios de cabecera y detalle observados en cada lote confirmado'
AS
WITH cambios AS (
  SELECT 'venta' AS entidad, dato.id AS registro_id, dato.id AS sale_id,
    dato.sale_status_id, dato.reference_voucher_id, dato.reference_movement_id,
    CAST(NULL AS INT) AS product_id, CAST(NULL AS INT) AS quantity, CAST(NULL AS DECIMAL(22,6)) AS price, dato.total,
    dato.change_type, foto.snapshot_at, dato.ingest_run_id, dato._source_file
  FROM farmacia_pharmacy_dispensation_sale_calidad AS dato
  INNER JOIN farmacia_pharmacy_dispensation_sale_fotos AS foto USING (ingest_run_id)
  WHERE foto.completo AND size(dato.motivos) = 0
  UNION ALL
  SELECT 'detalle', dato.id, dato.sale_id, NULL, NULL, NULL,
    dato.product_id, dato.quantity, dato.price, dato.total,
    dato.change_type, foto.snapshot_at, dato.ingest_run_id, dato._source_file
  FROM farmacia_pharmacy_dispensation_sale_detail_calidad AS dato
  INNER JOIN farmacia_pharmacy_dispensation_sale_detail_fotos AS foto USING (ingest_run_id)
  WHERE foto.completo AND size(dato.motivos) = 0
), secuencia AS (
  SELECT *,
    LAG(change_type) OVER por_registro AS operacion_anterior,
    LAG(sale_id) OVER por_registro AS venta_anterior,
    LAG(sale_status_id) OVER por_registro AS estado_anterior,
    LAG(reference_voucher_id) OVER por_registro AS comprobante_anterior,
    LAG(reference_movement_id) OVER por_registro AS movimiento_anterior,
    LAG(product_id) OVER por_registro AS producto_anterior,
    LAG(total) OVER por_registro AS importe_anterior,
    LAG(quantity) OVER por_registro AS cantidad_anterior,
    LAG(price) OVER por_registro AS precio_anterior
  FROM cambios
  WINDOW por_registro AS (PARTITION BY entidad, registro_id ORDER BY snapshot_at, ingest_run_id)
)
SELECT sha2(concat_ws(':', entidad, CAST(registro_id AS STRING), ingest_run_id), 256) AS cambio_id,
  entidad, registro_id, COALESCE(sale_id, venta_anterior) AS sale_id,
  CASE
    WHEN change_type = 'DELETE' THEN 'baja_observada'
    WHEN operacion_anterior IS NULL OR operacion_anterior = 'DELETE' THEN 'primera_observacion'
    WHEN entidad = 'venta' AND NOT (sale_status_id <=> estado_anterior) THEN 'cambio_estado'
    WHEN NOT (total <=> importe_anterior AND quantity <=> cantidad_anterior AND price <=> precio_anterior)
      THEN 'cambio_importe_o_cantidad'
    ELSE 'actualizacion_observada'
  END AS tipo_cambio,
  estado_anterior, sale_status_id, comprobante_anterior, reference_voucher_id, movimiento_anterior, reference_movement_id,
  producto_anterior, product_id, cantidad_anterior, quantity, precio_anterior, price, importe_anterior, total,
  snapshot_at AS observado_en, ingest_run_id, _source_file
FROM secuencia;

-- COMMAND ----------

CREATE OR REPLACE TABLE silver.farmacia.alertas_venta
USING DELTA
COMMENT 'Diferencias de cabecera y detalle para revisar sin descartar la operación'
AS
WITH detalle AS (
  SELECT sale_id, COUNT(*) AS lineas, SUM(total) AS total_detalle
  FROM pharmacy_dispensation_sale_detail
  GROUP BY sale_id
)
SELECT venta.id AS sale_id, venta.sale_status_id, venta.reference_voucher_id,
  venta.total, detalle.total_detalle, COALESCE(detalle.lineas, 0) AS lineas,
  CASE WHEN detalle.sale_id IS NULL THEN 'venta_sin_detalle' ELSE 'total_para_conciliar' END AS alerta,
  venta.ingest_run_id, venta.snapshot_at
FROM pharmacy_dispensation_sale AS venta
LEFT JOIN detalle ON detalle.sale_id = venta.id
WHERE detalle.sale_id IS NULL
  OR (venta.total IS NOT NULL AND detalle.total_detalle IS NOT NULL
    AND ABS(venta.total - detalle.total_detalle) > 0.01
    AND ABS(venta.total - FLOOR(detalle.total_detalle * 10) / 10) > 0.01);
