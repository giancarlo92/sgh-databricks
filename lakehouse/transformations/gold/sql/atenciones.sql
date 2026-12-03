-- El estado 3 identifica un encuentro completado en la bandeja de SGH.
CREATE TEMPORARY VIEW encuentros_activos AS
SELECT
  id AS encuentro_id,
  clinical_attention_id AS atencion_id,
  encounter_status_id AS estado_encuentro_id,
  encounter_status_id = 3 AS es_encuentro_completado,
  physician_user_id AS profesional_id,
  triage_at AS triaje_registrado_en,
  refraction_at AS refraccion_registrada_en,
  attended_at AS atencion_registrada_en,
  created_at AS encuentro_creado_en,
  updated_at AS encuentro_actualizado_en,
  array_distinct(concat(COALESCE(advertencias, array()), filter(array(
    CASE WHEN encounter_status_id = 3 AND attended_at IS NULL THEN 'encuentro_completado_sin_marca_atencion' END,
    CASE WHEN triage_at > refraction_at THEN 'refraccion_anterior_al_triaje' END
  ), advertencia -> advertencia IS NOT NULL))) AS advertencias_hitos
FROM silver.atenciones.clinical_encounter
WHERE is_active;

CREATE OR REFRESH MATERIALIZED VIEW gold.atenciones.flujo_atenciones (
  atencion_id                            INT           COMMENT 'Identificador de la atención (entrada de la bandeja de SGH)',
  cita_id                                INT           COMMENT 'Cita que originó la atención, si la hay',
  afiliacion_id                          INT           COMMENT 'Paciente atendido (afiliación)',
  cuenta_id                              INT           COMMENT 'Cuenta de cobro de la atención. Une con cuenta_id de caja',
  es_atencion_activa                     BOOLEAN       COMMENT 'La atención sigue activa en SGH',
  es_afiliacion_actual                   BOOLEAN       COMMENT 'La afiliación existe en su versión actual',
  es_afiliacion_activa                   BOOLEAN       COMMENT 'La afiliación está activa hoy',
  fecha_admision                         DATE          COMMENT 'Día de admisión del paciente. Fecha para contar atenciones',
  hora_admision                          STRING        COMMENT 'Hora de admisión registrada, en hora de Lima',
  atencion_creada_en                     TIMESTAMP     COMMENT 'Instante UTC en que se registró la atención',
  especialidad_id                        INT           COMMENT 'Especialidad de la atención',
  especialidad                           STRING        COMMENT 'Nombre de la especialidad de la atención',
  consultorio_id                         INT           COMMENT 'Consultorio de la atención',
  sede_id                                INT           COMMENT 'Sede de la cita de la atención. Une con dim_sede',
  sede_cita_actual_id                    INT           COMMENT 'Sede actual del bloque de la cita',
  profesional_cita_id                    STRING        COMMENT 'Profesional de la cita (quien tenía la agenda)',
  servicio_id                            INT           COMMENT 'Servicio facturado de la atención',
  financiador_id                         INT           COMMENT 'Fuente de financiamiento de la atención',
  plan_id                                INT           COMMENT 'Plan de producto que fija el arancel',
  estado_pago_id                         INT           COMMENT 'Estado de pago de la atención',
  encuentro_id                           INT           COMMENT 'Encuentro clínico elegido para la atención (el completado más reciente)',
  estado_encuentro_id                    SMALLINT      COMMENT 'Estado del encuentro clínico. 3 es completado',
  estado_bandeja_id                      INT           COMMENT 'Estado en la bandeja. Pendiente (1) si no hay encuentro',
  profesional_id                         STRING        COMMENT 'Profesional que atendió el encuentro. Une con dim_profesional',
  es_completada                          BOOLEAN       COMMENT 'La atención está activa y su encuentro completado. Filtro para atenciones completadas',
  triaje_registrado_en                   TIMESTAMP     COMMENT 'Instante UTC en que se registró el triaje',
  refraccion_registrada_en               TIMESTAMP     COMMENT 'Instante UTC en que se registró la refracción',
  atencion_registrada_en                 TIMESTAMP     COMMENT 'Instante UTC en que el médico registró la atención',
  fecha_atencion                         DATE          COMMENT 'Día de Lima en que el médico registró la atención',
  advertencias_hitos                     ARRAY<STRING> COMMENT 'Problemas en el orden o falta de hitos del encuentro',
  referencia_arancel_en                  TIMESTAMP     COMMENT 'Instante usado para buscar el arancel vigente: la cita o la admisión',
  estado_bandeja                         STRING        COMMENT 'Nombre del estado en la bandeja: Pendiente, Triaje realizado, Refracción o Atendido',
  arancel_id                             INT           COMMENT 'Versión del arancel vigente en la fecha de referencia',
  arancel_vigente_desde                  TIMESTAMP     COMMENT 'Inicio de esa versión del arancel',
  arancel_vigente_hasta                  TIMESTAMP     COMMENT 'Fin de esa versión del arancel',
  importe_arancel_planificado            DECIMAL(22,6) COMMENT 'Tarifa del servicio vigente en la fecha de la atención, en soles. No es lo cobrado',
  importe_arancel_catalogo_actual        DECIMAL(22,6) COMMENT 'Tarifa actual del catálogo para el servicio y plan, en soles',
  minutos_triaje_a_refraccion            DECIMAL(27,6) COMMENT 'Minutos del triaje a la refracción, si están en orden',
  minutos_triaje_a_registro_atencion     DECIMAL(27,6) COMMENT 'Minutos del triaje al registro de la atención médica',
  minutos_refraccion_a_registro_atencion DECIMAL(27,6) COMMENT 'Minutos de la refracción al registro de la atención médica'
)
COMMENT 'Una fila por atención de la bandeja, con sus hitos registrados y su arancel de referencia'
AS
WITH encuentros_por_atencion AS (
  SELECT *
  FROM encuentros_activos
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY atencion_id
    ORDER BY es_encuentro_completado DESC,
      greatest(atencion_registrada_en, refraccion_registrada_en, triaje_registrado_en,
        encuentro_actualizado_en, encuentro_creado_en) DESC,
      encuentro_id DESC
  ) = 1
),
bandeja AS (
  SELECT
    atencion.id AS atencion_id,
    atencion.appointment_id AS cita_id,
    atencion.affiliation_id AS afiliacion_id,
    atencion.account_number AS cuenta_id,
    atencion.is_active IS TRUE AS es_atencion_activa,
    afiliacion.id IS NOT NULL AS es_afiliacion_actual,
    COALESCE(afiliacion.is_active, false) AS es_afiliacion_activa,
    atencion.admission_date AS fecha_admision,
    atencion.admission_time AS hora_admision,
    atencion.created_at AS atencion_creada_en,
    atencion.clinical_specialty_id AS especialidad_id,
    especialidad.name AS especialidad,
    atencion.clinical_office_id AS consultorio_id,
    cita.sede_id,
    cita.sede_cita_actual_id,
    cita.profesional_id AS profesional_cita_id,
    atencion.service_catalog_id AS servicio_id,
    atencion.financing_source_id AS financiador_id,
    atencion.product_plan_id AS plan_id,
    atencion.payment_status_type_id AS estado_pago_id,
    encuentro.encuentro_id,
    encuentro.estado_encuentro_id,
    COALESCE(encuentro.estado_encuentro_id, 1) AS estado_bandeja_id,
    encuentro.profesional_id,
    atencion.is_active IS TRUE AND COALESCE(encuentro.es_encuentro_completado, false) AS es_completada,
    encuentro.triaje_registrado_en,
    encuentro.refraccion_registrada_en,
    encuentro.atencion_registrada_en,
    CAST(from_utc_timestamp(encuentro.atencion_registrada_en, 'America/Lima') AS DATE) AS fecha_atencion,
    COALESCE(encuentro.advertencias_hitos, array()) AS advertencias_hitos,
    -- El instante de referencia del arancel es la cita programada. Para una
    -- atención sin cita se usa la admisión registrada o la creación del registro.
    COALESCE(cita.inicio_programado, to_utc_timestamp(
      TRY_CAST(concat(atencion.admission_date, ' ', atencion.admission_time) AS TIMESTAMP), 'America/Lima'
    ), atencion.created_at) AS referencia_arancel_en
  FROM silver.atenciones.clinical_attention atencion
  LEFT JOIN encuentros_por_atencion encuentro ON encuentro.atencion_id = atencion.id
  LEFT JOIN gold.agendamiento_medico.fact_citas cita ON cita.cita_id = atencion.appointment_id
  LEFT JOIN silver.admision.affiliations afiliacion
    ON afiliacion.id = atencion.affiliation_id AND afiliacion.__END_AT IS NULL
  LEFT JOIN silver.configuracion.clinical_specialties especialidad
    ON especialidad.id = atencion.clinical_specialty_id
),
arancel_por_fecha AS (
  SELECT
    bandeja.atencion_id,
    arancel.arancel_id,
    arancel.importe_arancel,
    arancel.vigente_desde,
    arancel.vigente_hasta
  FROM bandeja
  INNER JOIN gold.configuracion.arancel_vigente arancel
    ON arancel.servicio_id = bandeja.servicio_id AND arancel.plan_id = bandeja.plan_id
   AND bandeja.referencia_arancel_en >= arancel.vigente_desde
   AND (arancel.vigente_hasta IS NULL OR bandeja.referencia_arancel_en < arancel.vigente_hasta)
   AND COALESCE(arancel.activo, true)
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY bandeja.atencion_id
    ORDER BY arancel.vigente_desde DESC, arancel.lote_desde DESC, arancel.arancel_id DESC
  ) = 1
),
arancel_actual AS (
  SELECT servicio_id, plan_id, importe_arancel
  FROM gold.configuracion.arancel_vigente
  WHERE vigente_hasta IS NULL AND COALESCE(activo, true)
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY servicio_id, plan_id ORDER BY vigente_desde DESC, lote_desde DESC, arancel_id DESC
  ) = 1
)
SELECT
  bandeja.*,
  estado.encounter_status_name AS estado_bandeja,
  arancel.arancel_id,
  arancel.vigente_desde AS arancel_vigente_desde,
  arancel.vigente_hasta AS arancel_vigente_hasta,
  arancel.importe_arancel AS importe_arancel_planificado,
  actual.importe_arancel AS importe_arancel_catalogo_actual,
  CASE WHEN bandeja.triaje_registrado_en <= bandeja.refraccion_registrada_en THEN
    timestampdiff(SECOND, bandeja.triaje_registrado_en, bandeja.refraccion_registrada_en) / 60.0
  END AS minutos_triaje_a_refraccion,
  CASE WHEN bandeja.triaje_registrado_en <= bandeja.atencion_registrada_en THEN
    timestampdiff(SECOND, bandeja.triaje_registrado_en, bandeja.atencion_registrada_en) / 60.0
  END AS minutos_triaje_a_registro_atencion,
  CASE WHEN bandeja.refraccion_registrada_en <= bandeja.atencion_registrada_en THEN
    timestampdiff(SECOND, bandeja.refraccion_registrada_en, bandeja.atencion_registrada_en) / 60.0
  END AS minutos_refraccion_a_registro_atencion
FROM bandeja
LEFT JOIN arancel_por_fecha arancel ON arancel.atencion_id = bandeja.atencion_id
LEFT JOIN arancel_actual actual ON actual.servicio_id = bandeja.servicio_id AND actual.plan_id = bandeja.plan_id
LEFT JOIN silver.atenciones.encounter_status estado
  ON estado.encounter_status_id = bandeja.estado_bandeja_id;

-- Máscaras de gold.seguridad (job SGH - Seguridad): la tabla pertenece al pipeline, así que se declaran aquí.
CREATE OR REFRESH MATERIALIZED VIEW gold.atenciones.fact_actividad_clinica (
  tipo_actividad            STRING COMMENT 'diagnostico, procedimiento o receta',
  actividad_id              INT COMMENT 'Identificador del diagnóstico, procedimiento o línea de receta',
  encuentro_id              INT COMMENT 'Encuentro clínico donde se registró',
  actividad_registrada_en   TIMESTAMP COMMENT 'Instante UTC del registro (emisión para recetas)',
  ojo                       STRING COMMENT 'Ojo del diagnóstico o procedimiento, si aplica',
  tipo_diagnostico_id       SMALLINT COMMENT 'Tipo de diagnóstico (solo diagnósticos)',
  rango_diagnostico_id      SMALLINT COMMENT 'Rango del diagnóstico: principal o secundario (solo diagnósticos)',
  diagnostico_asociado_id   INT COMMENT 'Diagnóstico al que se asocia el procedimiento',
  receta_id                 INT COMMENT 'Receta de la línea (solo recetas)',
  estado_receta_id          SMALLINT COMMENT 'Estado de la receta (solo recetas)',
  producto_id               INT COMMENT 'Medicamento recetado. Une con dim_producto (solo recetas)',
  cantidad_recetada         INT COMMENT 'Unidades recetadas en la línea',
  via_medicacion_id         SMALLINT COMMENT 'Vía de administración del medicamento',
  es_medicacion_externa     BOOLEAN COMMENT 'Medicamento fuera del catálogo de la farmacia',
  codigo                    STRING COMMENT 'Código CIE-10, de procedimiento o de producto. Categoría CIE-10 u oculto según el rol' MASK gold.seguridad.mascara_codigo_clinico USING COLUMNS (tipo_actividad),
  descripcion               STRING COMMENT 'Descripción del diagnóstico, procedimiento o medicamento. Categoría según el rol' MASK gold.seguridad.mascara_descripcion_clinica USING COLUMNS (tipo_actividad, codigo),
  descripcion_oftalmologica STRING COMMENT 'Descripción del catálogo oftalmológico del diagnóstico' MASK gold.seguridad.mascara_descripcion_clinica USING COLUMNS (tipo_actividad, codigo),
  fecha_operativa           DATE COMMENT 'Día de Lima del registro. Fecha para contar diagnósticos y recetas',
  atencion_id               INT COMMENT 'Atención a la que pertenece',
  cita_id                   INT COMMENT 'Cita de la atención',
  afiliacion_id             INT COMMENT 'Paciente (afiliación)',
  fecha_admision            DATE COMMENT 'Día de admisión de la atención',
  sede_id                   INT COMMENT 'Sede de la atención. Une con dim_sede',
  sede_cita_actual_id       INT COMMENT 'Sede actual del bloque de la cita',
  es_atencion_activa        BOOLEAN COMMENT 'La atención sigue activa',
  es_afiliacion_activa      BOOLEAN COMMENT 'La afiliación está activa hoy',
  especialidad_id           INT COMMENT 'Especialidad de la atención',
  especialidad              STRING COMMENT 'Nombre de la especialidad',
  profesional_id            STRING COMMENT 'Profesional del encuentro. Une con dim_profesional',
  es_encuentro_completado   BOOLEAN COMMENT 'El encuentro está completado'
)
COMMENT 'Una fila por diagnóstico activo, procedimiento activo o línea activa de receta con encuentro activo'
AS
WITH actividad AS (
  SELECT
    'diagnostico' AS tipo_actividad,
    diagnostico.id AS actividad_id,
    diagnostico.encounter_id AS encuentro_id,
    diagnostico.created_at AS actividad_registrada_en,
    diagnostico.cie10_code AS codigo,
    diagnostico.eye AS ojo,
    diagnostico.diagnosis_type_id AS tipo_diagnostico_id,
    diagnostico.diagnosis_rank_id AS rango_diagnostico_id,
    CAST(NULL AS INT) AS diagnostico_asociado_id,
    CAST(NULL AS INT) AS receta_id,
    CAST(NULL AS SMALLINT) AS estado_receta_id,
    CAST(NULL AS INT) AS producto_id,
    CAST(NULL AS INT) AS cantidad_recetada,
    CAST(NULL AS SMALLINT) AS via_medicacion_id,
    CAST(NULL AS BOOLEAN) AS es_medicacion_externa
  FROM silver.atenciones.encounter_diagnosis diagnostico
  WHERE diagnostico.is_active

  UNION ALL

  SELECT
    'procedimiento', procedimiento.id, procedimiento.encounter_id, procedimiento.created_at,
    procedimiento.procedure_code, procedimiento.eye, NULL, NULL, procedimiento.diagnosis_id,
    NULL, NULL, NULL, NULL, NULL, NULL
  FROM silver.atenciones.encounter_procedure procedimiento
  WHERE procedimiento.is_active

  UNION ALL

  SELECT
    'receta', linea.id, receta.encounter_id, COALESCE(receta.issued_at, linea.created_at),
    NULL, NULL, NULL, NULL, NULL,
    receta.id, receta.prescription_status_id, linea.pharmacy_product_id, linea.quantity,
    linea.medication_route_id, linea.is_external
  FROM silver.atenciones.prescription_detail linea
  INNER JOIN silver.atenciones.prescription receta ON receta.id = linea.prescription_id
  WHERE linea.is_active
)
SELECT
  actividad.* EXCEPT (codigo),
  COALESCE(actividad.codigo, producto.code, CAST(actividad.producto_id AS STRING)) AS codigo,
  COALESCE(oftalmologico.description, cie10.description, procedimiento.description, producto.name) AS descripcion,
  oftalmologico.description AS descripcion_oftalmologica,
  CAST(from_utc_timestamp(actividad.actividad_registrada_en, 'America/Lima') AS DATE) AS fecha_operativa,
  bandeja.atencion_id,
  bandeja.cita_id,
  bandeja.afiliacion_id,
  bandeja.fecha_admision,
  bandeja.sede_id,
  bandeja.sede_cita_actual_id,
  bandeja.es_atencion_activa,
  bandeja.es_afiliacion_activa,
  bandeja.especialidad_id,
  bandeja.especialidad,
  encuentro.profesional_id,
  encuentro.es_encuentro_completado
FROM actividad
INNER JOIN encuentros_activos encuentro ON encuentro.encuentro_id = actividad.encuentro_id
INNER JOIN gold.atenciones.flujo_atenciones bandeja ON bandeja.atencion_id = encuentro.atencion_id
LEFT JOIN silver.configuracion.cie10_clinical_ophthalmological oftalmologico
  ON actividad.tipo_actividad = 'diagnostico' AND oftalmologico.code = actividad.codigo
LEFT JOIN silver.configuracion.cie10_catalog cie10
  ON actividad.tipo_actividad = 'diagnostico' AND cie10.code = actividad.codigo
LEFT JOIN silver.configuracion.procedure_catalog procedimiento
  ON actividad.tipo_actividad = 'procedimiento' AND procedimiento.code = actividad.codigo
LEFT JOIN silver.farmacia.pharmacy_product producto
  ON producto.id = actividad.producto_id
 AND actividad.actividad_registrada_en >= producto.__START_AT.snapshot_at
 AND (producto.__END_AT IS NULL OR actividad.actividad_registrada_en < producto.__END_AT.snapshot_at)
QUALIFY ROW_NUMBER() OVER (
  PARTITION BY actividad.tipo_actividad, actividad.actividad_id ORDER BY producto.__START_AT DESC NULLS LAST
) = 1;

-- Para consumo: quién participó en cada encuentro clínico. Los dashboards no leen Silver.
CREATE OR REFRESH MATERIALIZED VIEW gold.atenciones.participacion_encuentro (
  encuentro_id   INT    COMMENT 'Encuentro clínico',
  rol            STRING COMMENT 'Consulta médica, Triaje o Refracción',
  profesional_id STRING COMMENT 'Profesional que participó. Une con dim_profesional'
)
COMMENT 'Una fila por encuentro clínico y profesional que participó: consulta médica, triaje o refracción'
AS
SELECT e.id AS encuentro_id, p.rol, p.profesional_id
FROM silver.atenciones.clinical_encounter AS e
LATERAL VIEW inline(array(
  named_struct('rol', 'Consulta médica', 'profesional_id', e.physician_user_id),
  named_struct('rol', 'Triaje', 'profesional_id', e.triage_user_id),
  named_struct('rol', 'Refracción', 'profesional_id', e.optometer_user_id)
)) p
WHERE p.profesional_id IS NOT NULL;
