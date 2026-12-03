-- Generado desde contract.json por lakehouse/transformations/silver/_tools/generate.py.
CREATE OR REFRESH PRIVATE STREAMING TABLE atenciones_encounter_anamnesis_cambios (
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
SELECT dato.`id`, dato.`encounter_id`, dato.`reason`, dato.`ocular_surgery_laser`, dato.`current_illness`, dato.`lenses`, dato.`family_history`, dato.`last_eye_exam`, dato.`ram`, dato.`uses_drops`, dato.`created_at`, dato.`updated_at`, dato.`created_by`, dato.`updated_by`, lote.ingest_run_id, lote.snapshot_at, dato._source_file, dato.change_type,
  COALESCE(dato.motivos, CAST(array() AS ARRAY<STRING>)) AS motivos,
  COALESCE(dato.advertencias, CAST(array() AS ARRAY<STRING>)) AS advertencias,
  COALESCE(foto.completo AND lote.archivo = concat(lote.ingest_run_id, '.json'), false) AS lote_visible,
  dato.ingest_run_id IS NOT NULL AS tiene_fila
FROM marcadores AS lote
LEFT JOIN atenciones_encounter_anamnesis_fotos AS foto ON lote.ingest_run_id = foto.ingest_run_id AND lote.snapshot_at = foto.snapshot_at
LEFT JOIN atenciones_encounter_anamnesis_calidad AS dato ON lote.ingest_run_id = dato.ingest_run_id;

CREATE TEMPORARY VIEW atenciones_encounter_anamnesis_cambios_validos AS
SELECT * EXCEPT (motivos, lote_visible, tiene_fila)
FROM STREAM(atenciones_encounter_anamnesis_cambios)
WHERE lote_visible AND tiene_fila AND size(motivos) = 0;

CREATE OR REFRESH STREAMING TABLE encounter_anamnesis
COMMENT 'encounter_anamnesis tipada desde cambios confirmados de Bronce'
TBLPROPERTIES ('pipelines.reset.allowed' = 'false');

CREATE FLOW aplicar_encounter_anamnesis AS AUTO CDC INTO encounter_anamnesis
FROM STREAM(atenciones_encounter_anamnesis_cambios_validos)
KEYS (`id`)
APPLY AS DELETE WHEN change_type = 'DELETE'
SEQUENCE BY STRUCT(snapshot_at, ingest_run_id)
COLUMNS * EXCEPT (change_type)
STORED AS SCD TYPE 1;
