-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
INSERT INTO silver.configuracion.cuarentena BY NAME
REPLACE WHERE modulo = 'farmacia' AND tabla IN ('pharmacy_product', 'pharmacy_product_plan', 'pharmacy_product_type', 'pharmacy_warehouse', 'pharmacy_warehouse_movement', 'pharmacy_warehouse_movement_detail', 'pharmacy_warehouse_stock', 'pharmacy_warehouse_stock_detail', 'pharmacy_warehouse_concept_type', 'pharmacy_warehouse_document_type', 'pharmacy_dispensation_pre_sale', 'pharmacy_dispensation_pre_sale_detail', 'pharmacy_dispensation_prescription_type', 'pharmacy_dispensation_sale', 'pharmacy_dispensation_sale_detail', 'pharmacy_dispensation_sale_status', 'pharmacy_dispensation_sale_type', 'frame_contract', 'frame_contract_detail')
WITH rechazos AS (
  SELECT 'pharmacy_product' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_product_calidad AS dato
  INNER JOIN farmacia_pharmacy_product_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_product', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_product_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_product_plan' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_product_plan_calidad AS dato
  INNER JOIN farmacia_pharmacy_product_plan_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_product_plan', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_product_plan_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_product_type' AS tabla, to_json(struct(dato.`product_type_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_product_type_calidad AS dato
  INNER JOIN farmacia_pharmacy_product_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_product_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_product_type_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_warehouse' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_warehouse_calidad AS dato
  INNER JOIN farmacia_pharmacy_warehouse_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_warehouse', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_warehouse_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_warehouse_movement' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_warehouse_movement_calidad AS dato
  INNER JOIN farmacia_pharmacy_warehouse_movement_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_warehouse_movement', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_warehouse_movement_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_warehouse_movement_detail' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_warehouse_movement_detail_calidad AS dato
  INNER JOIN farmacia_pharmacy_warehouse_movement_detail_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_warehouse_movement_detail', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_warehouse_movement_detail_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_warehouse_stock' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_warehouse_stock_calidad AS dato
  INNER JOIN farmacia_pharmacy_warehouse_stock_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_warehouse_stock', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_warehouse_stock_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_warehouse_stock_detail' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_warehouse_stock_detail_calidad AS dato
  INNER JOIN farmacia_pharmacy_warehouse_stock_detail_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_warehouse_stock_detail', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_warehouse_stock_detail_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_warehouse_concept_type' AS tabla, to_json(struct(dato.`concept_type_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_warehouse_concept_type_calidad AS dato
  INNER JOIN farmacia_pharmacy_warehouse_concept_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_warehouse_concept_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_warehouse_concept_type_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_warehouse_document_type' AS tabla, to_json(struct(dato.`document_type_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_warehouse_document_type_calidad AS dato
  INNER JOIN farmacia_pharmacy_warehouse_document_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_warehouse_document_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_warehouse_document_type_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_dispensation_pre_sale' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_dispensation_pre_sale_calidad AS dato
  INNER JOIN farmacia_pharmacy_dispensation_pre_sale_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_dispensation_pre_sale', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_dispensation_pre_sale_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_dispensation_pre_sale_detail' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_dispensation_pre_sale_detail_calidad AS dato
  INNER JOIN farmacia_pharmacy_dispensation_pre_sale_detail_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_dispensation_pre_sale_detail', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_dispensation_pre_sale_detail_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_dispensation_prescription_type' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_dispensation_prescription_type_calidad AS dato
  INNER JOIN farmacia_pharmacy_dispensation_prescription_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_dispensation_prescription_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_dispensation_prescription_type_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_dispensation_sale' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_dispensation_sale_calidad AS dato
  INNER JOIN farmacia_pharmacy_dispensation_sale_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_dispensation_sale', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_dispensation_sale_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_dispensation_sale_detail' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_dispensation_sale_detail_calidad AS dato
  INNER JOIN farmacia_pharmacy_dispensation_sale_detail_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_dispensation_sale_detail', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_dispensation_sale_detail_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_dispensation_sale_status' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_dispensation_sale_status_calidad AS dato
  INNER JOIN farmacia_pharmacy_dispensation_sale_status_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_dispensation_sale_status', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_dispensation_sale_status_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'pharmacy_dispensation_sale_type' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_pharmacy_dispensation_sale_type_calidad AS dato
  INNER JOIN farmacia_pharmacy_dispensation_sale_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'pharmacy_dispensation_sale_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_pharmacy_dispensation_sale_type_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'frame_contract' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_frame_contract_calidad AS dato
  INNER JOIN farmacia_frame_contract_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'frame_contract', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_frame_contract_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'frame_contract_detail' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM farmacia_frame_contract_detail_calidad AS dato
  INNER JOIN farmacia_frame_contract_detail_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'frame_contract_detail', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM farmacia_frame_contract_detail_fotos
  WHERE NOT completo
), agrupados AS (
  SELECT tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas,
    COUNT(*) AS ocurrencias
  FROM rechazos
  GROUP BY tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas
)
SELECT sha2(to_json(struct(tabla, clave, ingest_run_id, _source_file, motivos, filas_esperadas, filas_recibidas)), 256) AS id_rechazo,
  tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas, ocurrencias,
  'farmacia' AS modulo
FROM agrupados;
