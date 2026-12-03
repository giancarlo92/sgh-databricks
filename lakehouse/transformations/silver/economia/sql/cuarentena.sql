-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
INSERT INTO silver.configuracion.cuarentena BY NAME
REPLACE WHERE modulo = 'economia' AND tabla IN ('cash_register', 'cash_register_management', 'cash_in_out', 'cash_in_out_detail', 'cash_in_out_concept', 'payment_voucher', 'payment_voucher_detail', 'payment_voucher_payment', 'payment_plan_installments', 'payment_voucher_cancellation', 'payment_type', 'payment_status_type', 'voucher_status_type', 'voucher_type', 'credit_note')
WITH rechazos AS (
  SELECT 'cash_register' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_cash_register_calidad AS dato
  INNER JOIN economia_cash_register_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'cash_register', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_cash_register_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'cash_register_management' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_cash_register_management_calidad AS dato
  INNER JOIN economia_cash_register_management_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'cash_register_management', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_cash_register_management_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'cash_in_out' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_cash_in_out_calidad AS dato
  INNER JOIN economia_cash_in_out_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'cash_in_out', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_cash_in_out_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'cash_in_out_detail' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_cash_in_out_detail_calidad AS dato
  INNER JOIN economia_cash_in_out_detail_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'cash_in_out_detail', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_cash_in_out_detail_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'cash_in_out_concept' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_cash_in_out_concept_calidad AS dato
  INNER JOIN economia_cash_in_out_concept_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'cash_in_out_concept', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_cash_in_out_concept_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'payment_voucher' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_payment_voucher_calidad AS dato
  INNER JOIN economia_payment_voucher_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'payment_voucher', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_payment_voucher_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'payment_voucher_detail' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_payment_voucher_detail_calidad AS dato
  INNER JOIN economia_payment_voucher_detail_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'payment_voucher_detail', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_payment_voucher_detail_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'payment_voucher_payment' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_payment_voucher_payment_calidad AS dato
  INNER JOIN economia_payment_voucher_payment_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'payment_voucher_payment', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_payment_voucher_payment_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'payment_plan_installments' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_payment_plan_installments_calidad AS dato
  INNER JOIN economia_payment_plan_installments_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'payment_plan_installments', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_payment_plan_installments_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'payment_voucher_cancellation' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_payment_voucher_cancellation_calidad AS dato
  INNER JOIN economia_payment_voucher_cancellation_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'payment_voucher_cancellation', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_payment_voucher_cancellation_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'payment_type' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_payment_type_calidad AS dato
  INNER JOIN economia_payment_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'payment_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_payment_type_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'payment_status_type' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_payment_status_type_calidad AS dato
  INNER JOIN economia_payment_status_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'payment_status_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_payment_status_type_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'voucher_status_type' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_voucher_status_type_calidad AS dato
  INNER JOIN economia_voucher_status_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'voucher_status_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_voucher_status_type_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'voucher_type' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_voucher_type_calidad AS dato
  INNER JOIN economia_voucher_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'voucher_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_voucher_type_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'credit_note' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM economia_credit_note_calidad AS dato
  INNER JOIN economia_credit_note_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'credit_note', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM economia_credit_note_fotos
  WHERE NOT completo
), agrupados AS (
  SELECT tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas,
    COUNT(*) AS ocurrencias
  FROM rechazos
  GROUP BY tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas
)
SELECT sha2(to_json(struct(tabla, clave, ingest_run_id, _source_file, motivos, filas_esperadas, filas_recibidas)), 256) AS id_rechazo,
  tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas, ocurrencias,
  'economia' AS modulo
FROM agrupados;
