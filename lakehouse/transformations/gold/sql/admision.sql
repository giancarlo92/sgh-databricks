CREATE OR REFRESH MATERIALIZED VIEW gold.admision.fact_altas_afiliacion (
  afiliacion_id     INT       COMMENT 'Identificador de la afiliación (paciente) en SGH',
  fecha_alta        DATE      COMMENT 'Día de Lima en que se registró la afiliación. Fecha para contar pacientes nuevos',
  pais_id           INT       COMMENT 'País de residencia registrado en la afiliación',
  departamento_id   INT       COMMENT 'Departamento de residencia registrado',
  provincia_id      INT       COMMENT 'Provincia de residencia registrada',
  distrito_id       INT       COMMENT 'Distrito de residencia registrado',
  afiliacion_activa BOOLEAN   COMMENT 'Estado de la afiliación en SGH (activa o inactiva)',
  registro_activo   BOOLEAN   COMMENT 'Falso si el registro fue dado de baja en SGH',
  version_vigente   BOOLEAN   COMMENT 'Verdadero si es la versión actual de la afiliación en Silver',
  observado_desde   TIMESTAMP COMMENT 'Instante UTC desde el que se observa esta versión de la afiliación'
)
COMMENT 'Una fila por afiliación con la fecha de alta registrada en el historial Silver'
AS
SELECT a.id AS afiliacion_id,
       CAST(from_utc_timestamp(a.affiliation_date, 'America/Lima') AS DATE) AS fecha_alta,
       a.country_id AS pais_id, a.department_id AS departamento_id,
       a.province_id AS provincia_id, a.district_id AS distrito_id,
       a.status AS afiliacion_activa, a.is_active AS registro_activo,
       a.__END_AT IS NULL AS version_vigente, a.__START_AT.snapshot_at AS observado_desde
FROM silver.admision.affiliations a
QUALIFY row_number() OVER (PARTITION BY a.id ORDER BY a.__START_AT DESC) = 1;

CREATE OR REFRESH MATERIALIZED VIEW gold.admision.afiliaciones_corte (
  fecha_corte            DATE   COMMENT 'Día de cierre del corte. Para un total use una sola fecha: sumar varias fechas repite afiliaciones',
  pais_id                INT    COMMENT 'País de residencia registrado',
  departamento_id        INT    COMMENT 'Departamento de residencia registrado',
  provincia_id           INT    COMMENT 'Provincia de residencia registrada',
  distrito_id            INT    COMMENT 'Distrito de residencia registrado',
  registros_vigentes     BIGINT COMMENT 'Afiliaciones con versión vigente al cierre de ese día',
  afiliaciones_activas   BIGINT COMMENT 'Afiliaciones activas y no dadas de baja al cierre del día',
  afiliaciones_inactivas BIGINT COMMENT 'Afiliaciones inactivas pero no dadas de baja al cierre del día',
  registros_desactivados BIGINT COMMENT 'Afiliaciones dadas de baja al cierre del día'
)
COMMENT 'Afiliaciones por cierre de día y zona geográfica dentro de la historia observada'
AS
WITH vigencias AS (
  SELECT a.id, a.country_id, a.department_id, a.province_id, a.district_id,
         a.status, a.is_active,
         a.__START_AT.snapshot_at AS desde, a.__END_AT.snapshot_at AS hasta
  FROM silver.admision.affiliations a
),
cortes AS (
  SELECT fecha, inicio_dia_siguiente_utc - INTERVAL 1 MICROSECOND AS corte
  FROM gold.configuracion.dim_fecha
  WHERE fecha <= CAST(from_utc_timestamp(current_timestamp(), 'America/Lima') AS DATE)
)
SELECT c.fecha AS fecha_corte,
       a.country_id AS pais_id, a.department_id AS departamento_id,
       a.province_id AS provincia_id, a.district_id AS distrito_id,
       COUNT(*) AS registros_vigentes,
       COUNT_IF(a.is_active IS TRUE AND a.status IS TRUE) AS afiliaciones_activas,
       COUNT_IF(a.is_active IS TRUE AND a.status IS FALSE) AS afiliaciones_inactivas,
       COUNT_IF(a.is_active IS FALSE) AS registros_desactivados
FROM cortes c
JOIN vigencias a ON a.desde <= c.corte AND (c.corte < a.hasta OR a.hasta IS NULL)
GROUP BY c.fecha, a.country_id, a.department_id, a.province_id, a.district_id;

-- Máscaras de gold.seguridad (job SGH - Seguridad): la tabla pertenece al pipeline, así que se declaran aquí.
CREATE OR REFRESH MATERIALIZED VIEW gold.admision.dim_paciente (
  afiliacion_id     INT COMMENT 'Identificador de la afiliación (paciente). Une con afiliacion_id de los hechos',
  numero_historia   INT COMMENT 'Número de historia clínica. Oculto para analistas' MASK gold.seguridad.mascara_historia,
  paciente          STRING COMMENT 'Nombre completo: apellidos y nombres. Iniciales o código según el rol' MASK gold.seguridad.mascara_paciente USING COLUMNS (nombres, apellidos, afiliacion_id),
  apellidos         STRING COMMENT 'Apellidos del paciente. Solo la inicial según el rol' MASK gold.seguridad.mascara_inicial,
  nombres           STRING COMMENT 'Nombres del paciente. Solo la inicial según el rol' MASK gold.seguridad.mascara_inicial,
  tipo_documento_id INT COMMENT 'Tipo de documento de identidad',
  documento         STRING COMMENT 'Documento de identidad. Solo los 3 últimos caracteres según el rol' MASK gold.seguridad.mascara_documento,
  fecha_nacimiento  DATE COMMENT 'Fecha de nacimiento. 1 de enero de su año según el rol' MASK gold.seguridad.mascara_nacimiento,
  sexo_id           INT COMMENT 'Código de sexo',
  sexo              STRING COMMENT 'Sexo registrado',
  telefono          STRING COMMENT 'Teléfono. Parcial u oculto según el rol' MASK gold.seguridad.mascara_telefono,
  email             STRING COMMENT 'Correo electrónico. Parcial u oculto según el rol' MASK gold.seguridad.mascara_email,
  direccion         STRING COMMENT 'Dirección. Solo administrador y clínico' MASK gold.seguridad.mascara_reservado,
  afiliacion_activa BOOLEAN COMMENT 'Estado de la afiliación en SGH (activa o inactiva)',
  registro_activo   BOOLEAN COMMENT 'Falso si el registro fue dado de baja en SGH'
)
COMMENT 'Una fila por afiliación vigente con los datos del paciente que muestran los reportes de SGH'
AS
SELECT a.id AS afiliacion_id, a.history_number AS numero_historia,
       NULLIF(TRIM(concat_ws(' ', a.paternal_last_name, a.maternal_last_name, a.first_name, a.second_name)), '') AS paciente,
       NULLIF(TRIM(concat_ws(' ', a.paternal_last_name, a.maternal_last_name)), '') AS apellidos,
       NULLIF(TRIM(concat_ws(' ', a.first_name, a.second_name)), '') AS nombres,
       a.document_type_id AS tipo_documento_id, a.document AS documento,
       a.birth_date AS fecha_nacimiento, a.sex_id AS sexo_id, s.sex_name AS sexo,
       a.phone AS telefono, a.email, a.address AS direccion,
       a.status AS afiliacion_activa, a.is_active AS registro_activo
FROM silver.admision.affiliations a
LEFT JOIN silver.admision.sex s ON s.sex_id = a.sex_id
WHERE a.__END_AT IS NULL;
