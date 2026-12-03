-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
INSERT INTO silver.configuracion.cuarentena BY NAME
REPLACE WHERE modulo = 'centro_quirurgico' AND tabla IN ('surgery_schedule', 'surgery_schedule_eye', 'surgery_schedule_eye_procedure', 'surgery_record', 'surgery_record_eye', 'surgery_record_eye_diagnosis', 'surgery_record_eye_procedure', 'surgery_record_team', 'surgery_suspension', 'surgery_suspension_detail', 'surgery_suspension_group', 'surgery_suspension_reason', 'anesthesia_type', 'operating_room', 'surgery_destination', 'surgery_monitoring_type', 'surgery_shift', 'surgery_team_role', 'surgery_type')
WITH rechazos AS (
  SELECT 'surgery_schedule' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_schedule_calidad AS dato
  INNER JOIN cirugia_surgery_schedule_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_schedule', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_schedule_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_schedule_eye' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_schedule_eye_calidad AS dato
  INNER JOIN cirugia_surgery_schedule_eye_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_schedule_eye', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_schedule_eye_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_schedule_eye_procedure' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_schedule_eye_procedure_calidad AS dato
  INNER JOIN cirugia_surgery_schedule_eye_procedure_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_schedule_eye_procedure', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_schedule_eye_procedure_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_record' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_record_calidad AS dato
  INNER JOIN cirugia_surgery_record_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_record', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_record_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_record_eye' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_record_eye_calidad AS dato
  INNER JOIN cirugia_surgery_record_eye_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_record_eye', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_record_eye_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_record_eye_diagnosis' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_record_eye_diagnosis_calidad AS dato
  INNER JOIN cirugia_surgery_record_eye_diagnosis_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_record_eye_diagnosis', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_record_eye_diagnosis_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_record_eye_procedure' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_record_eye_procedure_calidad AS dato
  INNER JOIN cirugia_surgery_record_eye_procedure_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_record_eye_procedure', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_record_eye_procedure_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_record_team' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_record_team_calidad AS dato
  INNER JOIN cirugia_surgery_record_team_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_record_team', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_record_team_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_suspension' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_suspension_calidad AS dato
  INNER JOIN cirugia_surgery_suspension_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_suspension', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_suspension_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_suspension_detail' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_suspension_detail_calidad AS dato
  INNER JOIN cirugia_surgery_suspension_detail_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_suspension_detail', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_suspension_detail_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_suspension_group' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_suspension_group_calidad AS dato
  INNER JOIN cirugia_surgery_suspension_group_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_suspension_group', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_suspension_group_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_suspension_reason' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_suspension_reason_calidad AS dato
  INNER JOIN cirugia_surgery_suspension_reason_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_suspension_reason', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_suspension_reason_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'anesthesia_type' AS tabla, to_json(struct(dato.`anesthesia_type_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_anesthesia_type_calidad AS dato
  INNER JOIN cirugia_anesthesia_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'anesthesia_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_anesthesia_type_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'operating_room' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_operating_room_calidad AS dato
  INNER JOIN cirugia_operating_room_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'operating_room', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_operating_room_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_destination' AS tabla, to_json(struct(dato.`surgery_destination_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_destination_calidad AS dato
  INNER JOIN cirugia_surgery_destination_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_destination', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_destination_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_monitoring_type' AS tabla, to_json(struct(dato.`monitoring_type_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_monitoring_type_calidad AS dato
  INNER JOIN cirugia_surgery_monitoring_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_monitoring_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_monitoring_type_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_shift' AS tabla, to_json(struct(dato.`surgery_shift_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_shift_calidad AS dato
  INNER JOIN cirugia_surgery_shift_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_shift', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_shift_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_team_role' AS tabla, to_json(struct(dato.`surgery_team_role_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_team_role_calidad AS dato
  INNER JOIN cirugia_surgery_team_role_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_team_role', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_team_role_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'surgery_type' AS tabla, to_json(struct(dato.`surgery_type_id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM cirugia_surgery_type_calidad AS dato
  INNER JOIN cirugia_surgery_type_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'surgery_type', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM cirugia_surgery_type_fotos
  WHERE NOT completo
), agrupados AS (
  SELECT tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas,
    COUNT(*) AS ocurrencias
  FROM rechazos
  GROUP BY tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas
)
SELECT sha2(to_json(struct(tabla, clave, ingest_run_id, _source_file, motivos, filas_esperadas, filas_recibidas)), 256) AS id_rechazo,
  tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas, ocurrencias,
  'centro_quirurgico' AS modulo
FROM agrupados;
