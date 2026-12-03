-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
INSERT INTO silver.configuracion.cuarentena BY NAME
REPLACE WHERE modulo = 'agendamiento_medico' AND tabla IN ('appointment_status', 'appointments', 'physician_schedule_blocks', 'appointment_reschedules', 'recurring_fixed_holidays', 'specific_year_holidays')
WITH rechazos AS (
  SELECT 'appointment_status' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM agenda_appointment_status_calidad AS dato
  INNER JOIN agenda_appointment_status_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'appointment_status', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM agenda_appointment_status_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'appointments' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM agenda_appointments_calidad AS dato
  INNER JOIN agenda_appointments_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'appointments', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM agenda_appointments_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'physician_schedule_blocks' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM agenda_physician_schedule_blocks_calidad AS dato
  INNER JOIN agenda_physician_schedule_blocks_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'physician_schedule_blocks', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM agenda_physician_schedule_blocks_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'appointment_reschedules' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM agenda_appointment_reschedules_calidad AS dato
  INNER JOIN agenda_appointment_reschedules_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'appointment_reschedules', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM agenda_appointment_reschedules_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'recurring_fixed_holidays' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM agenda_recurring_fixed_holidays_calidad AS dato
  INNER JOIN agenda_recurring_fixed_holidays_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'recurring_fixed_holidays', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM agenda_recurring_fixed_holidays_fotos
  WHERE NOT completo
  UNION ALL
  SELECT 'specific_year_holidays' AS tabla, to_json(struct(dato.`id`)) AS clave,
    dato.ingest_run_id, foto.snapshot_at, dato._source_file, dato.motivos,
    CAST(NULL AS BIGINT) AS filas_esperadas, CAST(NULL AS BIGINT) AS filas_recibidas
  FROM agenda_specific_year_holidays_calidad AS dato
  INNER JOIN agenda_specific_year_holidays_fotos AS foto ON dato.ingest_run_id = foto.ingest_run_id
  WHERE size(dato.motivos) > 0
  UNION ALL
  SELECT 'specific_year_holidays', NULL, ingest_run_id, snapshot_at, NULL, array('lote_incompleto'),
    filas_esperadas, filas_recibidas
  FROM agenda_specific_year_holidays_fotos
  WHERE NOT completo
), agrupados AS (
  SELECT tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas,
    COUNT(*) AS ocurrencias
  FROM rechazos
  GROUP BY tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas
)
SELECT sha2(to_json(struct(tabla, clave, ingest_run_id, _source_file, motivos, filas_esperadas, filas_recibidas)), 256) AS id_rechazo,
  tabla, clave, ingest_run_id, snapshot_at, _source_file, motivos, filas_esperadas, filas_recibidas, ocurrencias,
  'agendamiento_medico' AS modulo
FROM agrupados;
