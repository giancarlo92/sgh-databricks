-- Configuraciones y Personal comparten la publicación de Gold.
CREATE OR REFRESH MATERIALIZED VIEW gold.configuracion.dim_fecha (
  fecha                    DATE          COMMENT 'Día del calendario de Lima. Une con las fechas de los hechos',
  fecha_id                 INT           COMMENT 'Fecha como número AAAAMMDD',
  anio                     INT           COMMENT 'Año',
  trimestre                INT           COMMENT 'Trimestre del año, 1 a 4',
  mes                      INT           COMMENT 'Mes del año, 1 a 12',
  inicio_mes               DATE          COMMENT 'Primer día del mes',
  dia_iso                  INT           COMMENT 'Día de la semana ISO: 1 lunes a 7 domingo',
  semana_iso               INT           COMMENT 'Semana ISO del año',
  inicio_semana            DATE          COMMENT 'Lunes de la semana',
  es_fin_de_semana         BOOLEAN       COMMENT 'Sábado o domingo',
  es_feriado               BOOLEAN       COMMENT 'Feriado fijo o del año según SGH',
  feriados                 ARRAY<STRING> COMMENT 'Nombres de los feriados del día',
  inicio_dia_utc           TIMESTAMP     COMMENT 'Inicio del día de Lima en UTC',
  inicio_dia_siguiente_utc TIMESTAMP     COMMENT 'Inicio del día siguiente de Lima en UTC'
)
COMMENT 'Un día operativo de Lima por fila con calendario y feriados de SGH'
AS
WITH fechas AS (
  SELECT CAST(from_utc_timestamp(affiliation_date, 'America/Lima') AS DATE) AS fecha
  FROM silver.admision.affiliations
  UNION ALL SELECT appointment_date FROM silver.agendamiento_medico.appointments
  UNION ALL SELECT admission_date FROM silver.atenciones.clinical_attention
  UNION ALL SELECT issue_date FROM silver.economia.payment_voucher
  UNION ALL SELECT due_date FROM silver.economia.payment_plan_installments
  UNION ALL SELECT CAST(from_utc_timestamp(created_at, 'America/Lima') AS DATE)
    FROM silver.farmacia.pharmacy_dispensation_sale
  UNION ALL SELECT surgery_date FROM silver.centro_quirurgico.surgery_record
  UNION ALL SELECT CAST(from_utc_timestamp(current_timestamp(), 'America/Lima') AS DATE)
),
limites AS (
  SELECT make_date(year(MIN(fecha)), 1, 1) AS desde,
         make_date(year(MAX(fecha)), 12, 31) AS hasta
  FROM fechas
),
dias AS (
  SELECT explode(sequence(desde, hasta, INTERVAL 1 DAY)) AS fecha FROM limites
),
feriados_fijos AS (
  SELECT month AS mes, day AS dia, sort_array(collect_set(name)) AS feriados
  FROM silver.agendamiento_medico.recurring_fixed_holidays
  GROUP BY month, day
),
feriados_anuales AS (
  SELECT date AS fecha, sort_array(collect_set(name)) AS feriados
  FROM silver.agendamiento_medico.specific_year_holidays
  GROUP BY date
)
SELECT d.fecha,
       CAST(date_format(d.fecha, 'yyyyMMdd') AS INT) AS fecha_id,
       year(d.fecha) AS anio,
       quarter(d.fecha) AS trimestre,
       month(d.fecha) AS mes,
       trunc(d.fecha, 'MM') AS inicio_mes,
       weekday(d.fecha) + 1 AS dia_iso,
       weekofyear(d.fecha) AS semana_iso,
       date_sub(d.fecha, weekday(d.fecha)) AS inicio_semana,
       weekday(d.fecha) IN (5, 6) AS es_fin_de_semana,
       COALESCE(size(f.feriados) > 0, FALSE) OR COALESCE(size(a.feriados) > 0, FALSE) AS es_feriado,
       sort_array(array_union(COALESCE(f.feriados, array()), COALESCE(a.feriados, array()))) AS feriados,
       to_utc_timestamp(CAST(d.fecha AS TIMESTAMP), 'America/Lima') AS inicio_dia_utc,
       to_utc_timestamp(CAST(date_add(d.fecha, 1) AS TIMESTAMP), 'America/Lima') AS inicio_dia_siguiente_utc
FROM dias d
LEFT JOIN feriados_fijos f ON f.mes = month(d.fecha) AND f.dia = dayofmonth(d.fecha)
LEFT JOIN feriados_anuales a ON a.fecha = d.fecha;

CREATE OR REFRESH MATERIALIZED VIEW gold.configuracion.dim_sede (
  sede_id       INT       COMMENT 'Identificador de la sede. Une con sede_id o sede_reporte_id de los hechos',
  nombre        STRING    COMMENT 'Nombre de la sede: SEDE NORTE, SEDE CENTRO, SEDE SUR o SEDE LAGO',
  ciudad        STRING    COMMENT 'Ciudad de la sede',
  region        STRING    COMMENT 'Región de la sede',
  pais          STRING    COMMENT 'País de la sede',
  orden         INT       COMMENT 'Orden de presentación',
  activo        BOOLEAN   COMMENT 'La sede está activa hoy. Las sedes inactivas tienen historia',
  vigente_desde TIMESTAMP COMMENT 'Instante desde el que rige esta versión'
)
COMMENT 'Una fila por sede con la versión vigente observada'
AS
SELECT id AS sede_id, name AS nombre, city AS ciudad, region, country AS pais,
       sort_order AS orden, is_active AS activo, __START_AT.snapshot_at AS vigente_desde
FROM silver.configuracion.branch
WHERE __END_AT IS NULL;

CREATE OR REFRESH MATERIALIZED VIEW gold.configuracion.dim_consultorio (
  consultorio_id       INT       COMMENT 'Identificador del consultorio',
  codigo               STRING    COMMENT 'Código del consultorio',
  nombre               STRING    COMMENT 'Nombre del consultorio',
  especialidad_id      INT       COMMENT 'Especialidad del consultorio',
  servicio_id          INT       COMMENT 'Servicio del consultorio',
  grupo_consultorio_id INT       COMMENT 'Grupo de consultorios',
  activo               BOOLEAN   COMMENT 'El consultorio está activo',
  vigente_desde        TIMESTAMP COMMENT 'Instante desde el que rige esta versión'
)
COMMENT 'Consultorios con especialidad, servicio y grupo de la versión vigente'
AS
SELECT id AS consultorio_id, code AS codigo, name AS nombre,
       clinical_specialty_id AS especialidad_id, service_catalog_id AS servicio_id,
       clinical_office_group_id AS grupo_consultorio_id, is_active AS activo,
       __START_AT.snapshot_at AS vigente_desde
FROM silver.configuracion.clinical_offices
WHERE __END_AT IS NULL;

CREATE OR REFRESH MATERIALIZED VIEW gold.configuracion.dim_servicio (
  servicio_id                 INT     COMMENT 'Identificador del servicio',
  codigo                      STRING  COMMENT 'Código del servicio',
  nombre                      STRING  COMMENT 'Nombre del servicio',
  centro_costo_id             INT     COMMENT 'Centro de costo',
  es_procedimiento_quirurgico BOOLEAN COMMENT 'El servicio es un procedimiento quirúrgico',
  activo                      BOOLEAN COMMENT 'El servicio está activo'
)
COMMENT 'Catálogo vigente de servicios normalizado para reportes'
AS
SELECT id AS servicio_id, code AS codigo, name AS nombre, cost_center_id AS centro_costo_id,
       is_surgical_procedure AS es_procedimiento_quirurgico, is_active AS activo
FROM silver.configuracion.service_catalog;

CREATE OR REFRESH MATERIALIZED VIEW gold.configuracion.arancel_vigente (
  arancel_id      INT           COMMENT 'Identificador de la tarifa',
  servicio_id     INT           COMMENT 'Servicio de la tarifa',
  plan_id         INT           COMMENT 'Plan de producto de la tarifa',
  importe_arancel DECIMAL(22,6) COMMENT 'Tarifa en soles',
  activo          BOOLEAN       COMMENT 'La tarifa está activa',
  vigente_desde   TIMESTAMP     COMMENT 'Inicio de vigencia observada',
  vigente_hasta   TIMESTAMP     COMMENT 'Fin de vigencia observada (vacío si sigue vigente)',
  lote_desde      STRING        COMMENT 'Lote de carga que abrió la versión',
  lote_hasta      STRING        COMMENT 'Lote de carga que cerró la versión'
)
COMMENT 'Versiones observadas del arancel por servicio y plan con vigencia semiabierta'
AS
SELECT id AS arancel_id, service_catalog_id AS servicio_id, product_plan_id AS plan_id,
       CAST(price AS DECIMAL(22, 6)) AS importe_arancel, is_active AS activo,
       __START_AT.snapshot_at AS vigente_desde, __END_AT.snapshot_at AS vigente_hasta,
       __START_AT.ingest_run_id AS lote_desde, __END_AT.ingest_run_id AS lote_hasta
FROM silver.configuracion.service_catalog_product_plan;

-- Máscaras de gold.seguridad (job SGH - Seguridad): la tabla pertenece al pipeline, así que se declaran aquí.
CREATE OR REFRESH MATERIALIZED VIEW gold.personal.dim_profesional (
  profesional_id          STRING COMMENT 'Identificador del usuario de Personal. Une con profesional_id, cirujano_id, cajero_id y vendedor_id',
  profesional_asignado_id STRING COMMENT 'Mismo identificador, para uniones de asignación',
  nombre                  STRING COMMENT 'Nombre y apellido. Analistas: Dr. Gi. Z. (oftalmólogos) o G. Z. (los demás). Vacío sin rol' MASK gold.seguridad.mascara_profesional USING COLUMNS (profesion),
  cmp                     STRING COMMENT 'Colegiatura del Colegio Médico del Perú',
  rne                     STRING COMMENT 'Registro Nacional de Especialista',
  rol_id                  INT COMMENT 'Rol en SGH',
  rol                     STRING COMMENT 'Nombre del rol en SGH',
  profesion_id            INT COMMENT 'Profesión',
  profesion               STRING COMMENT 'Nombre de la profesión',
  colegio_id              INT COMMENT 'Colegio profesional',
  colegio                 STRING COMMENT 'Nombre del colegio profesional',
  activo                  BOOLEAN COMMENT 'El usuario está activo',
  vigente_desde           TIMESTAMP COMMENT 'Instante desde el que rige esta versión'
)
COMMENT 'Una fila por integrante de Personal con su identificador de usuario y su nombre'
AS
SELECT u.id AS profesional_id, u.id AS profesional_asignado_id,
       NULLIF(TRIM(concat_ws(' ', u.name, u.last_name)), '') AS nombre,
       u.cmp, u.rne, u.rol_id,
       r.name AS rol, u.profession_id AS profesion_id, p.profession_name AS profesion,
       u.college_id AS colegio_id, c.college_name AS colegio,
       u.is_active AS activo, u.__START_AT.snapshot_at AS vigente_desde
FROM silver.personal.user_details u
LEFT JOIN silver.personal.roles r ON r.id = u.rol_id
LEFT JOIN silver.personal.profession p ON p.profession_id = u.profession_id
LEFT JOIN silver.personal.professional_college c ON c.college_id = u.college_id
WHERE u.__END_AT IS NULL;

CREATE OR REFRESH MATERIALIZED VIEW gold.personal.asignacion_especialidad (
  asignacion_id       INT       COMMENT 'Identificador de la asignación',
  profesional_id      STRING    COMMENT 'Profesional. Une con dim_profesional',
  especialidad_id     INT       COMMENT 'Especialidad asignada',
  especialidad        STRING    COMMENT 'Nombre de la especialidad',
  activo              BOOLEAN   COMMENT 'La asignación está activa',
  profesional_activo  BOOLEAN   COMMENT 'El profesional está activo',
  especialidad_activa BOOLEAN   COMMENT 'La especialidad está activa',
  vigente_desde       TIMESTAMP COMMENT 'Instante desde el que rige esta versión'
)
COMMENT 'Una fila por asignación vigente de un profesional a una especialidad'
AS
SELECT a.id AS asignacion_id, a.user_id AS profesional_id,
       a.clinical_specialty_id AS especialidad_id, e.name AS especialidad,
       a.is_active AS activo, u.activo AS profesional_activo, e.is_active AS especialidad_activa,
       a.__START_AT.snapshot_at AS vigente_desde
FROM silver.personal.user_clinical_specialties a
LEFT JOIN gold.personal.dim_profesional u ON u.profesional_id = a.user_id
LEFT JOIN silver.configuracion.clinical_specialties e ON e.id = a.clinical_specialty_id
WHERE a.__END_AT IS NULL;
