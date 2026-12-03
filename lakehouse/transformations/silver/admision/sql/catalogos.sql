CREATE TEMPORARY VIEW admision_catalogos_tipados AS
WITH origen AS (
  SELECT 'document_type' AS tabla, document_type_id AS clave_original, document_type_name AS nombre_original,
    document_type_abbreviation AS codigo_original, CAST(NULL AS STRING) AS padre_original,
    length AS longitud_original, ingest_run_id, _source_file, _rescued_data
  FROM bronze.admision.document_type
  UNION ALL
  SELECT 'country' AS tabla, country_id AS clave_original, country_name AS nombre_original,
    country_abbreviation AS codigo_original, CAST(NULL AS STRING) AS padre_original,
    CAST(NULL AS STRING) AS longitud_original, ingest_run_id, _source_file, _rescued_data
  FROM bronze.admision.country
  UNION ALL
  SELECT 'departments' AS tabla, department_id AS clave_original, department_name AS nombre_original,
    CAST(NULL AS STRING) AS codigo_original, CAST(NULL AS STRING) AS padre_original,
    CAST(NULL AS STRING) AS longitud_original, ingest_run_id, _source_file, _rescued_data
  FROM bronze.admision.departments
  UNION ALL
  SELECT 'province' AS tabla, province_id AS clave_original, province_name AS nombre_original,
    CAST(NULL AS STRING) AS codigo_original, department_id AS padre_original,
    CAST(NULL AS STRING) AS longitud_original, ingest_run_id, _source_file, _rescued_data
  FROM bronze.admision.province
  UNION ALL
  SELECT 'district' AS tabla, district_id AS clave_original, district_name AS nombre_original,
    CAST(NULL AS STRING) AS codigo_original, province_id AS padre_original,
    CAST(NULL AS STRING) AS longitud_original, ingest_run_id, _source_file, _rescued_data
  FROM bronze.admision.district
  UNION ALL
  SELECT 'sex' AS tabla, sex_id AS clave_original, sex_name AS nombre_original,
    CAST(NULL AS STRING) AS codigo_original, CAST(NULL AS STRING) AS padre_original,
    CAST(NULL AS STRING) AS longitud_original, ingest_run_id, _source_file, _rescued_data
  FROM bronze.admision.sex
  UNION ALL
  SELECT 'marital_status' AS tabla, marital_status_id AS clave_original, marital_status_name AS nombre_original,
    CAST(NULL AS STRING) AS codigo_original, CAST(NULL AS STRING) AS padre_original,
    CAST(NULL AS STRING) AS longitud_original, ingest_run_id, _source_file, _rescued_data
  FROM bronze.admision.marital_status
  UNION ALL
  SELECT 'instruction_level' AS tabla, education_level_id AS clave_original, education_level_name AS nombre_original,
    CAST(NULL AS STRING) AS codigo_original, CAST(NULL AS STRING) AS padre_original,
    CAST(NULL AS STRING) AS longitud_original, ingest_run_id, _source_file, _rescued_data
  FROM bronze.admision.instruction_level
  UNION ALL
  SELECT 'occupation' AS tabla, occupation_id AS clave_original, occupation_name AS nombre_original,
    CAST(NULL AS STRING) AS codigo_original, CAST(NULL AS STRING) AS padre_original,
    CAST(NULL AS STRING) AS longitud_original, ingest_run_id, _source_file, _rescued_data
  FROM bronze.admision.occupation
  UNION ALL
  SELECT 'language' AS tabla, language_id AS clave_original, language_name AS nombre_original,
    language_code AS codigo_original, CAST(NULL AS STRING) AS padre_original,
    CAST(NULL AS STRING) AS longitud_original, ingest_run_id, _source_file, _rescued_data
  FROM bronze.admision.language
  UNION ALL
  SELECT 'ethnicity' AS tabla, ethnicity_id AS clave_original, ethnicity_name AS nombre_original,
    CAST(NULL AS STRING) AS codigo_original, CAST(NULL AS STRING) AS padre_original,
    CAST(NULL AS STRING) AS longitud_original, ingest_run_id, _source_file, _rescued_data
  FROM bronze.admision.ethnicity
  UNION ALL
  SELECT 'religion' AS tabla, religion_id AS clave_original, religion_name AS nombre_original,
    CAST(NULL AS STRING) AS codigo_original, CAST(NULL AS STRING) AS padre_original,
    CAST(NULL AS STRING) AS longitud_original, ingest_run_id, _source_file, _rescued_data
  FROM bronze.admision.religion
), tipados AS (
  SELECT tabla, TRY_CAST(clave_original AS INT) AS id, NULLIF(TRIM(nombre_original), '') AS nombre,
    CASE WHEN tabla = 'country' THEN UPPER(NULLIF(TRIM(codigo_original), ''))
      ELSE NULLIF(TRIM(codigo_original), '') END AS codigo,
    TRY_CAST(padre_original AS INT) AS padre_id,
    TRY_CAST(NULLIF(TRIM(longitud_original), '') AS INT) AS longitud,
    clave_original, NULLIF(TRIM(longitud_original), '') AS longitud_original,
    ingest_run_id, _source_file, _rescued_data
  FROM origen
)
SELECT tipados.*, lotes.snapshot_at,
  COUNT(*) OVER (PARTITION BY tipados.tabla, tipados.ingest_run_id, tipados.id) AS repeticiones_clave
FROM tipados
INNER JOIN admision_lotes_confirmados AS lotes ON tipados.ingest_run_id = lotes.ingest_run_id;

-- COMMAND ----------

CREATE TEMPORARY VIEW admision_catalogos_calidad AS
WITH padres AS (
  SELECT tabla, ingest_run_id, id
  FROM admision_catalogos_tipados
  WHERE tabla IN ('departments', 'province')
    AND id IS NOT NULL AND nombre IS NOT NULL AND repeticiones_clave = 1 AND _rescued_data IS NULL
)
SELECT dato.*, filter(array(
  CASE WHEN dato.id IS NULL THEN 'clave_invalida' END,
  CASE WHEN dato.id IS NOT NULL AND dato.repeticiones_clave > 1 THEN 'clave_duplicada_en_lote' END,
  CASE WHEN dato.nombre IS NULL THEN 'nombre_requerido' END,
  CASE WHEN dato.longitud_original IS NOT NULL AND (dato.longitud IS NULL OR dato.longitud <= 0)
    THEN 'longitud_documento_invalida' END,
  CASE WHEN dato.tabla IN ('province', 'district') AND padre.id IS NULL THEN 'jerarquia_geografica_invalida' END,
  CASE WHEN dato._rescued_data IS NOT NULL THEN 'datos_rescatados' END
), motivo -> motivo IS NOT NULL) AS motivos
FROM admision_catalogos_tipados AS dato
LEFT JOIN padres AS padre ON dato.ingest_run_id = padre.ingest_run_id AND dato.padre_id = padre.id
  AND padre.tabla = CASE dato.tabla WHEN 'province' THEN 'departments' WHEN 'district' THEN 'province' END;

-- COMMAND ----------

CREATE TEMPORARY VIEW admision_catalogos_lotes AS
WITH esperados AS (
  SELECT lote.ingest_run_id, lote.snapshot_at, esperado.tabla, esperado.resultado.rows AS filas_esperadas
  FROM admision_lotes_confirmados AS lote
  CROSS JOIN LATERAL explode(lote.tables) AS esperado(tabla, resultado)
  WHERE esperado.tabla <> 'affiliations'
), observados AS (
  SELECT tabla, ingest_run_id, COUNT(*) AS filas_recibidas, COUNT_IF(size(motivos) > 0) AS filas_rechazadas
  FROM admision_catalogos_calidad
  GROUP BY tabla, ingest_run_id
)
SELECT esperado.*,
  CASE WHEN esperado.tabla IN ('departments', 'province', 'district') THEN 'geografia' ELSE esperado.tabla END AS grupo,
  COALESCE(observado.filas_recibidas, 0) AS filas_recibidas,
  COALESCE(observado.filas_rechazadas, 0) AS filas_rechazadas,
  COALESCE(observado.filas_recibidas, 0) = esperado.filas_esperadas AS completo
FROM esperados AS esperado
LEFT JOIN observados AS observado USING (tabla, ingest_run_id);

-- COMMAND ----------

CREATE TEMPORARY VIEW admision_catalogos_vigentes AS
WITH grupos_validos AS (
  SELECT grupo, ingest_run_id, snapshot_at
  FROM admision_catalogos_lotes
  GROUP BY grupo, ingest_run_id, snapshot_at
  HAVING COUNT(*) = CASE WHEN grupo = 'geografia' THEN 3 ELSE 1 END
    AND BOOL_AND(completo AND filas_rechazadas = 0)
), fotos_elegidas AS (
  SELECT grupo, ingest_run_id
  FROM grupos_validos
  QUALIFY ROW_NUMBER() OVER (PARTITION BY grupo ORDER BY snapshot_at DESC, ingest_run_id DESC) = 1
)
SELECT calidad.tabla, calidad.id, calidad.nombre, calidad.codigo, calidad.longitud, calidad.padre_id,
  calidad.ingest_run_id, calidad.snapshot_at, calidad._source_file
FROM admision_catalogos_calidad AS calidad
INNER JOIN fotos_elegidas AS foto ON calidad.ingest_run_id = foto.ingest_run_id
  AND foto.grupo = CASE WHEN calidad.tabla IN ('departments', 'province', 'district') THEN 'geografia' ELSE calidad.tabla END;
