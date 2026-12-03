-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REFRESH PRIVATE STREAMING TABLE atenciones_clinical_encounter_cambios (
  CONSTRAINT lote_visible EXPECT (lote_visible) ON VIOLATION FAIL UPDATE,
  CONSTRAINT fila_valida EXPECT (size(motivos) = 0),
  CONSTRAINT plausibilidad EXPECT (size(advertencias) = 0)
)
TBLPROPERTIES ('pipelines.reset.allowed' = 'false')
AS
WITH marcadores AS (
  SELECT run_id AS ingest_run_id, TRY_CAST(snapshot_at AS TIMESTAMP) AS snapshot_at,
    _metadata.file_name AS archivo
  FROM STREAM read_files(
    '${sgh.silver.control_path}/commits', format => 'json', pathGlobFilter => '*.json',
    schema => 'run_id STRING, snapshot_at STRING'
  )
)
SELECT dato.`id`, dato.`clinical_attention_id`, dato.`encounter_status_id`, dato.`physician_user_id`, dato.`resident_user_id`, dato.`technologist_user_id`, dato.`triage_user_id`, dato.`triage_at`, dato.`attended_at`, dato.`observations`, dato.`is_active`, dato.`created_at`, dato.`updated_at`, dato.`created_by`, dato.`updated_by`, dato.`refraction_at`, dato.`optometer_user_id`, lote.ingest_run_id, lote.snapshot_at, dato._source_file, dato.change_type,
  COALESCE(dato.motivos, CAST(array() AS ARRAY<STRING>)) AS motivos,
  COALESCE(dato.advertencias, CAST(array() AS ARRAY<STRING>)) AS advertencias,
  COALESCE(foto.completo AND lote.archivo = concat(lote.ingest_run_id, '.json'), false) AS lote_visible,
  dato.ingest_run_id IS NOT NULL AS tiene_fila
FROM marcadores AS lote
LEFT JOIN atenciones_clinical_encounter_fotos AS foto ON lote.ingest_run_id = foto.ingest_run_id AND lote.snapshot_at = foto.snapshot_at
LEFT JOIN atenciones_clinical_encounter_calidad AS dato ON lote.ingest_run_id = dato.ingest_run_id;

CREATE TEMPORARY VIEW atenciones_clinical_encounter_cambios_validos AS
SELECT * EXCEPT (motivos, lote_visible, tiene_fila)
FROM STREAM(atenciones_clinical_encounter_cambios)
WHERE lote_visible AND tiene_fila AND size(motivos) = 0;

CREATE OR REFRESH STREAMING TABLE clinical_encounter
COMMENT 'clinical_encounter tipada desde cambios confirmados de Bronce'
TBLPROPERTIES ('pipelines.reset.allowed' = 'false');

CREATE FLOW aplicar_clinical_encounter AS AUTO CDC INTO clinical_encounter
FROM STREAM(atenciones_clinical_encounter_cambios_validos)
KEYS (`id`)
APPLY AS DELETE WHEN change_type = 'DELETE'
SEQUENCE BY STRUCT(snapshot_at, ingest_run_id)
COLUMNS * EXCEPT (change_type)
STORED AS SCD TYPE 1;
