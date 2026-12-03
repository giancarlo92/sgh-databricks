-- Cada confirmación llega tras la carga verificada de Bronce. Si faltan datos visibles,
-- la expectativa falla antes de consumir la confirmación y el reintento vuelve a leerla.
CREATE OR REFRESH PRIVATE STREAMING TABLE admision_afiliaciones_calidad (
  CONSTRAINT lote_bronce_visible EXPECT (lote_visible) ON VIOLATION FAIL UPDATE,
  CONSTRAINT afiliacion_valida EXPECT (size(motivos) = 0),
  CONSTRAINT plausibilidad_afiliacion EXPECT (size(advertencias) = 0)
)
TBLPROPERTIES ('pipelines.reset.allowed' = 'false')
AS
WITH confirmaciones AS (
  SELECT run_id AS ingest_run_id, TRY_CAST(snapshot_at AS TIMESTAMP) AS snapshot_at,
    _metadata.file_name AS archivo_confirmacion
  FROM STREAM read_files(
    '${sgh.admision.control_path}/commits',
    format => 'json',
    pathGlobFilter => '*.json',
    schema => 'run_id STRING, snapshot_at STRING'
  )
), afiliaciones_bronce AS (
  SELECT a.*,
    COUNT(*) OVER (PARTITION BY ingest_run_id) AS filas_del_lote,
    COUNT(*) OVER (PARTITION BY ingest_run_id, id) AS repeticiones_clave
  FROM bronze.admision.affiliations AS a
), catalogos_presentes AS (
  SELECT ingest_run_id
  FROM admision_catalogos_lotes
  GROUP BY ingest_run_id
  HAVING COUNT(*) = 12 AND BOOL_AND(completo)
), claves AS (
  SELECT tabla, ingest_run_id, id, padre_id
  FROM admision_catalogos_calidad
  WHERE size(motivos) = 0
), tipadas AS (
  SELECT confirmacion.ingest_run_id, confirmacion.snapshot_at,
    TRY_CAST(NULLIF(TRIM(a.id), '') AS INT) AS id,
    TRY_CAST(NULLIF(TRIM(a.history_number), '') AS INT) AS history_number,
    TRY_CAST(NULLIF(TRIM(a.affiliation_date), '') AS TIMESTAMP) AS affiliation_date,
    TRY_CAST(NULLIF(TRIM(a.status), '') AS BOOLEAN) AS status,
    TRY_CAST(NULLIF(TRIM(a.document_type_id), '') AS INT) AS document_type_id,
    NULLIF(TRIM(a.document), '') AS document,
    NULLIF(TRIM(a.paternal_last_name), '') AS paternal_last_name,
    NULLIF(TRIM(a.maternal_last_name), '') AS maternal_last_name,
    NULLIF(TRIM(a.first_name), '') AS first_name,
    NULLIF(TRIM(a.second_name), '') AS second_name,
    TRY_CAST(NULLIF(TRIM(a.sex_id), '') AS INT) AS sex_id,
    TRY_CAST(NULLIF(TRIM(a.religion_id), '') AS INT) AS religion_id,
    TRY_CAST(NULLIF(TRIM(a.language_id), '') AS INT) AS language_id,
    TRY_CAST(NULLIF(TRIM(a.ethnicity_id), '') AS INT) AS ethnicity_id,
    TRY_CAST(NULLIF(TRIM(a.birth_date), '') AS DATE) AS birth_date,
    TRY_CAST(NULLIF(TRIM(a.civil_status_id), '') AS INT) AS civil_status_id,
    TRY_CAST(NULLIF(TRIM(a.education_level_id), '') AS INT) AS education_level_id,
    TRY_CAST(NULLIF(TRIM(a.occupation_id), '') AS INT) AS occupation_id,
    NULLIF(TRIM(a.email), '') AS email,
    NULLIF(TRIM(a.phone), '') AS phone,
    TRY_CAST(NULLIF(TRIM(a.relative_document_type_id), '') AS INT) AS relative_document_type_id,
    NULLIF(TRIM(a.relative_document), '') AS relative_document,
    NULLIF(TRIM(a.relative_paternal_last_name), '') AS relative_paternal_last_name,
    NULLIF(TRIM(a.relative_maternal_last_name), '') AS relative_maternal_last_name,
    NULLIF(TRIM(a.relative_first_name), '') AS relative_first_name,
    NULLIF(TRIM(a.relative_second_name), '') AS relative_second_name,
    TRY_CAST(NULLIF(TRIM(a.country_id), '') AS INT) AS country_id,
    TRY_CAST(NULLIF(TRIM(a.department_id), '') AS INT) AS department_id,
    TRY_CAST(NULLIF(TRIM(a.province_id), '') AS INT) AS province_id,
    TRY_CAST(NULLIF(TRIM(a.district_id), '') AS INT) AS district_id,
    NULLIF(TRIM(a.address), '') AS address,
    TRY_CAST(NULLIF(TRIM(a.is_active), '') AS BOOLEAN) AS is_active,
    TRY_CAST(NULLIF(TRIM(a.created_at), '') AS TIMESTAMP) AS created_at,
    TRY_CAST(NULLIF(TRIM(a.updated_at), '') AS TIMESTAMP) AS updated_at,
    NULLIF(TRIM(a.created_by), '') AS created_by,
    NULLIF(TRIM(a.updated_by), '') AS updated_by,
    a.change_type, a._source_file, a._rescued_data,
    a.ingest_run_id IS NOT NULL AS tiene_fila,
    a.repeticiones_clave,
    COALESCE(
      confirmacion.archivo_confirmacion = concat(confirmacion.ingest_run_id, '.json')
      AND lote.ingest_run_id IS NOT NULL
      AND catalogos.ingest_run_id IS NOT NULL
      AND lote.tables['affiliations'].rows = COALESCE(a.filas_del_lote, 0),
      false
    ) AS lote_visible,
    struct(a.id, a.history_number, a.affiliation_date, a.status, a.document_type_id, a.sex_id, a.religion_id, a.language_id, a.ethnicity_id, a.birth_date, a.civil_status_id, a.education_level_id, a.occupation_id, a.relative_document_type_id, a.country_id, a.department_id, a.province_id, a.district_id, a.is_active, a.created_at, a.updated_at) AS originales
  FROM confirmaciones AS confirmacion
  LEFT JOIN admision_lotes_confirmados AS lote
    ON confirmacion.ingest_run_id = lote.ingest_run_id AND confirmacion.snapshot_at = lote.snapshot_at
  LEFT JOIN catalogos_presentes AS catalogos ON confirmacion.ingest_run_id = catalogos.ingest_run_id
  LEFT JOIN afiliaciones_bronce AS a ON confirmacion.ingest_run_id = a.ingest_run_id
)
SELECT t.* EXCEPT (_rescued_data, repeticiones_clave, originales),
  concat(
    filter(array(
      CASE WHEN t.tiene_fila AND t.id IS NULL THEN 'clave_requerida:id' END,
      CASE WHEN t.tiene_fila AND t.repeticiones_clave > 1 THEN 'clave_duplicada_en_lote' END,
      CASE WHEN t.tiene_fila AND NOT COALESCE(t.change_type IN ('UPSERT', 'DELETE'), false) THEN 'operacion_invalida' END,
      CASE WHEN t._rescued_data IS NOT NULL THEN 'datos_rescatados' END
    ), motivo -> motivo IS NOT NULL),
    CASE WHEN t.change_type = 'UPSERT' THEN filter(array(
      CASE WHEN t.affiliation_date IS NULL AND NULLIF(TRIM(t.originales.affiliation_date), '') IS NOT NULL THEN 'tipo_invalido:affiliation_date'
        WHEN t.affiliation_date IS NULL THEN 'campo_requerido:affiliation_date'
      END,
      CASE WHEN t.status IS NULL AND NULLIF(TRIM(t.originales.status), '') IS NOT NULL THEN 'tipo_invalido:status'
        WHEN t.status IS NULL THEN 'campo_requerido:status'
      END,
      CASE WHEN t.document_type_id IS NULL AND NULLIF(TRIM(t.originales.document_type_id), '') IS NOT NULL THEN 'tipo_invalido:document_type_id'
        WHEN t.document_type_id IS NULL THEN 'campo_requerido:document_type_id'
      END,
      CASE WHEN t.sex_id IS NULL AND NULLIF(TRIM(t.originales.sex_id), '') IS NOT NULL THEN 'tipo_invalido:sex_id'
      END,
      CASE WHEN t.civil_status_id IS NULL AND NULLIF(TRIM(t.originales.civil_status_id), '') IS NOT NULL THEN 'tipo_invalido:civil_status_id'
      END,
      CASE WHEN t.education_level_id IS NULL AND NULLIF(TRIM(t.originales.education_level_id), '') IS NOT NULL THEN 'tipo_invalido:education_level_id'
      END,
      CASE WHEN t.occupation_id IS NULL AND NULLIF(TRIM(t.originales.occupation_id), '') IS NOT NULL THEN 'tipo_invalido:occupation_id'
      END,
      CASE WHEN t.country_id IS NULL AND NULLIF(TRIM(t.originales.country_id), '') IS NOT NULL THEN 'tipo_invalido:country_id'
        WHEN t.country_id IS NULL THEN 'campo_requerido:country_id'
      END,
      CASE WHEN t.department_id IS NULL AND NULLIF(TRIM(t.originales.department_id), '') IS NOT NULL THEN 'tipo_invalido:department_id'
      END,
      CASE WHEN t.province_id IS NULL AND NULLIF(TRIM(t.originales.province_id), '') IS NOT NULL THEN 'tipo_invalido:province_id'
      END,
      CASE WHEN t.district_id IS NULL AND NULLIF(TRIM(t.originales.district_id), '') IS NOT NULL THEN 'tipo_invalido:district_id'
      END,
      CASE WHEN t.history_number IS NULL AND NULLIF(TRIM(t.originales.history_number), '') IS NOT NULL THEN 'tipo_invalido:history_number'
      END,
      CASE WHEN t.religion_id IS NULL AND NULLIF(TRIM(t.originales.religion_id), '') IS NOT NULL THEN 'tipo_invalido:religion_id'
      END,
      CASE WHEN t.language_id IS NULL AND NULLIF(TRIM(t.originales.language_id), '') IS NOT NULL THEN 'tipo_invalido:language_id'
      END,
      CASE WHEN t.ethnicity_id IS NULL AND NULLIF(TRIM(t.originales.ethnicity_id), '') IS NOT NULL THEN 'tipo_invalido:ethnicity_id'
      END,
      CASE WHEN t.birth_date IS NULL AND NULLIF(TRIM(t.originales.birth_date), '') IS NOT NULL THEN 'tipo_invalido:birth_date'
      END,
      CASE WHEN t.relative_document_type_id IS NULL AND NULLIF(TRIM(t.originales.relative_document_type_id), '') IS NOT NULL THEN 'tipo_invalido:relative_document_type_id'
      END,
      CASE WHEN t.is_active IS NULL AND NULLIF(TRIM(t.originales.is_active), '') IS NOT NULL THEN 'tipo_invalido:is_active'
        WHEN t.is_active IS NULL THEN 'campo_requerido:is_active'
      END,
      CASE WHEN t.created_at IS NULL AND NULLIF(TRIM(t.originales.created_at), '') IS NOT NULL THEN 'tipo_invalido:created_at'
        WHEN t.created_at IS NULL THEN 'campo_requerido:created_at'
      END,
      CASE WHEN t.updated_at IS NULL AND NULLIF(TRIM(t.originales.updated_at), '') IS NOT NULL THEN 'tipo_invalido:updated_at'
      END,
    CASE WHEN t.document_type_id IS NOT NULL AND documento.id IS NULL THEN 'referencia_invalida:document_type_id' END,
    CASE WHEN t.sex_id IS NOT NULL AND sexo.id IS NULL THEN 'referencia_invalida:sex_id' END,
    CASE WHEN t.civil_status_id IS NOT NULL AND estado_civil.id IS NULL THEN 'referencia_invalida:civil_status_id' END,
    CASE WHEN t.education_level_id IS NOT NULL AND instruccion.id IS NULL THEN 'referencia_invalida:education_level_id' END,
    CASE WHEN t.occupation_id IS NOT NULL AND ocupacion.id IS NULL THEN 'referencia_invalida:occupation_id' END,
    CASE WHEN t.country_id IS NOT NULL AND pais.id IS NULL THEN 'referencia_invalida:country_id' END,
    CASE WHEN t.department_id IS NOT NULL AND departamento.id IS NULL THEN 'referencia_invalida:department_id' END,
    CASE WHEN t.province_id IS NOT NULL AND provincia.id IS NULL THEN 'referencia_invalida:province_id' END,
    CASE WHEN t.district_id IS NOT NULL AND distrito.id IS NULL THEN 'referencia_invalida:district_id' END,
      CASE WHEN t.department_id IS NOT NULL AND provincia.padre_id <> t.department_id THEN 'provincia_fuera_del_departamento' END,
      CASE WHEN t.province_id IS NOT NULL AND distrito.padre_id <> t.province_id THEN 'distrito_fuera_de_la_provincia' END
    ), motivo -> motivo IS NOT NULL) ELSE array() END
  ) AS motivos,
  filter(array(
    CASE WHEN t.change_type = 'UPSERT' AND CAST(t.affiliation_date AS DATE) > CAST(t.snapshot_at AS DATE)
      THEN 'fecha_afiliacion_posterior_al_lote' END,
    CASE WHEN t.change_type = 'UPSERT' AND t.updated_at < t.created_at
      THEN 'actualizacion_anterior_a_creacion' END
  ), advertencia -> advertencia IS NOT NULL) AS advertencias
FROM tipadas AS t
LEFT JOIN claves AS documento ON t.ingest_run_id = documento.ingest_run_id
  AND documento.tabla = 'document_type' AND t.document_type_id = documento.id
LEFT JOIN claves AS sexo ON t.ingest_run_id = sexo.ingest_run_id
  AND sexo.tabla = 'sex' AND t.sex_id = sexo.id
LEFT JOIN claves AS estado_civil ON t.ingest_run_id = estado_civil.ingest_run_id
  AND estado_civil.tabla = 'marital_status' AND t.civil_status_id = estado_civil.id
LEFT JOIN claves AS instruccion ON t.ingest_run_id = instruccion.ingest_run_id
  AND instruccion.tabla = 'instruction_level' AND t.education_level_id = instruccion.id
LEFT JOIN claves AS ocupacion ON t.ingest_run_id = ocupacion.ingest_run_id
  AND ocupacion.tabla = 'occupation' AND t.occupation_id = ocupacion.id
LEFT JOIN claves AS pais ON t.ingest_run_id = pais.ingest_run_id
  AND pais.tabla = 'country' AND t.country_id = pais.id
LEFT JOIN claves AS departamento ON t.ingest_run_id = departamento.ingest_run_id
  AND departamento.tabla = 'departments' AND t.department_id = departamento.id
LEFT JOIN claves AS provincia ON t.ingest_run_id = provincia.ingest_run_id
  AND provincia.tabla = 'province' AND t.province_id = provincia.id
LEFT JOIN claves AS distrito ON t.ingest_run_id = distrito.ingest_run_id
  AND distrito.tabla = 'district' AND t.district_id = distrito.id;

CREATE TEMPORARY VIEW admision_afiliaciones_validas AS
SELECT * EXCEPT (lote_visible, tiene_fila, motivos)
FROM STREAM(admision_afiliaciones_calidad)
WHERE lote_visible AND tiene_fila AND size(motivos) = 0;

CREATE OR REFRESH STREAMING TABLE affiliations
COMMENT 'Afiliaciones completas con vigencia de estado y ubicación'
TBLPROPERTIES ('pipelines.reset.allowed' = 'false');

CREATE FLOW aplicar_afiliaciones AS AUTO CDC INTO affiliations
FROM STREAM(admision_afiliaciones_validas)
KEYS (id)
APPLY AS DELETE WHEN change_type = 'DELETE'
SEQUENCE BY STRUCT(snapshot_at, ingest_run_id)
COLUMNS * EXCEPT (change_type)
STORED AS SCD TYPE 2
TRACK HISTORY ON status, is_active, country_id, department_id, province_id, district_id;
