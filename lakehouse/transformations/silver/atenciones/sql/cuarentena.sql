-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
INSERT INTO silver.configuracion.cuarentena BY NAME
REPLACE WHERE modulo = 'atenciones' AND tabla IN ('clinical_attention', 'clinical_encounter', 'encounter_triage', 'encounter_anamnesis', 'encounter_exam', 'encounter_diagnosis', 'encounter_procedure', 'encounter_refraction', 'encounter_refraction_detail', 'encounter_files', 'medical_order', 'medical_order_detail', 'prescription', 'prescription_detail', 'prescription_status', 'diagnosis_rank', 'diagnosis_type', 'encounter_status', 'medication_route')
WITH rechazos AS (
  SELECT 'clinical_attention' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_clinical_attention_calidad AS dato
  INNER JOIN atenciones_clinical_attention_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'clinical_attention', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_clinical_attention_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'clinical_encounter' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_clinical_encounter_calidad AS dato
  INNER JOIN atenciones_clinical_encounter_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'clinical_encounter', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_clinical_encounter_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'encounter_triage' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_encounter_triage_calidad AS dato
  INNER JOIN atenciones_encounter_triage_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'encounter_triage', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_encounter_triage_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'encounter_anamnesis' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_encounter_anamnesis_calidad AS dato
  INNER JOIN atenciones_encounter_anamnesis_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'encounter_anamnesis', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_encounter_anamnesis_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'encounter_exam' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_encounter_exam_calidad AS dato
  INNER JOIN atenciones_encounter_exam_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'encounter_exam', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_encounter_exam_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'encounter_diagnosis' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_encounter_diagnosis_calidad AS dato
  INNER JOIN atenciones_encounter_diagnosis_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'encounter_diagnosis', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_encounter_diagnosis_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'encounter_procedure' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_encounter_procedure_calidad AS dato
  INNER JOIN atenciones_encounter_procedure_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'encounter_procedure', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_encounter_procedure_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'encounter_refraction' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_encounter_refraction_calidad AS dato
  INNER JOIN atenciones_encounter_refraction_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'encounter_refraction', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_encounter_refraction_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'encounter_refraction_detail' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_encounter_refraction_detail_calidad AS dato
  INNER JOIN atenciones_encounter_refraction_detail_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'encounter_refraction_detail', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_encounter_refraction_detail_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'encounter_files' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_encounter_files_calidad AS dato
  INNER JOIN atenciones_encounter_files_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'encounter_files', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_encounter_files_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'medical_order' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_medical_order_calidad AS dato
  INNER JOIN atenciones_medical_order_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'medical_order', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_medical_order_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'medical_order_detail' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_medical_order_detail_calidad AS dato
  INNER JOIN atenciones_medical_order_detail_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'medical_order_detail', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_medical_order_detail_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'prescription' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_prescription_calidad AS dato
  INNER JOIN atenciones_prescription_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'prescription', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_prescription_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'prescription_detail' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_prescription_detail_calidad AS dato
  INNER JOIN atenciones_prescription_detail_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'prescription_detail', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_prescription_detail_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'prescription_status' AS tabla, to_json(struct(dato.`prescription_status_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_prescription_status_calidad AS dato
  INNER JOIN atenciones_prescription_status_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'prescription_status', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_prescription_status_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'diagnosis_rank' AS tabla, to_json(struct(dato.`diagnosis_rank_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_diagnosis_rank_calidad AS dato
  INNER JOIN atenciones_diagnosis_rank_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'diagnosis_rank', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_diagnosis_rank_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'diagnosis_type' AS tabla, to_json(struct(dato.`diagnosis_type_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_diagnosis_type_calidad AS dato
  INNER JOIN atenciones_diagnosis_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'diagnosis_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_diagnosis_type_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'encounter_status' AS tabla, to_json(struct(dato.`encounter_status_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_encounter_status_calidad AS dato
  INNER JOIN atenciones_encounter_status_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'encounter_status', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_encounter_status_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'medication_route' AS tabla, to_json(struct(dato.`medication_route_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM atenciones_medication_route_calidad AS dato
  INNER JOIN atenciones_medication_route_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'medication_route', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM atenciones_medication_route_fotos
  WHERE NOT completo
), agrupados AS (
  SELECT tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas,
    COUNT(*) AS ocurrencias
  FROM rechazos
  GROUP BY tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas
)
SELECT sha2(to_json(struct(tabla, clave, ingest_run_id, _source_file, motivos, filas_esperadas, filas_recibidas)), 256) AS id_rechazo,
  tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas, ocurrencias,
  'atenciones' AS modulo
FROM agrupados;
