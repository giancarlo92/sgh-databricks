-- Admisión inventada: pacientes y sus catálogos.
CREATE OR REPLACE TEMPORARY VIEW origen_affiliations AS
WITH copias AS (
  -- Error a propósito: 1 de cada 100 pacientes se registró dos veces, con otro número.
  SELECT *, id AS persona FROM g_pacientes
  UNION ALL
  SELECT 1000000 + id, corte, es_mujer, date_add(alta, 3), id FROM g_pacientes
  WHERE azar(concat('repetido', id)) < 0.01 AND date_add(alta, 3) < corte
), datos AS (
  SELECT *, concat('p', persona) AS c, date_add(alta, 20 + persona % 30) AS dia_cambio FROM copias
)
SELECT id, 10000 + id AS history_number, lima(alta, 500 + id % 400) AS affiliation_date, azar(concat('estado', c)) >= 0.02 AS status,
  IF(azar(concat('tipo doc', c)) < 0.97, 1, 2) AS document_type_id,
  -- Vacíos a propósito: 3 de cada 100 sin documento y 1 de cada 100 sin sexo.
  IF(azar(concat('sin doc', c)) < 0.03, NULL, CAST(70000000 + persona AS STRING)) AS document,
  apellido(concat('paterno', c)) AS paternal_last_name, apellido(concat('materno', c)) AS maternal_last_name,
  IF(es_mujer, nombre_mujer(concat('1', c)), nombre_hombre(concat('1', c))) AS first_name,
  IF(azar(concat('dos', c)) < 0.5, IF(es_mujer, nombre_mujer(concat('2', c)), nombre_hombre(concat('2', c))), NULL) AS second_name,
  IF(azar(concat('sin sexo', c)) < 0.01, NULL, IF(es_mujer, 2, 1)) AS sex_id, 1 AS religion_id, 1 AS language_id, 1 AS ethnicity_id,
  date_sub(DATE'2022-01-01', CAST(sqrt(azar(concat('edad', c))) * 30000 AS INT)) AS birth_date,
  1 + CAST(FLOOR(azar(concat('civil', c)) * 5) AS INT) AS civil_status_id,
  1 + CAST(FLOOR(azar(concat('estudios', c)) * 9) AS INT) AS education_level_id,
  1 + CAST(FLOOR(azar(concat('oficio', c)) * 10) AS INT) AS occupation_id,
  CASE WHEN azar(concat('correo', c)) < 0.02 THEN 'sin correo'
    WHEN azar(concat('correo', c)) < 0.5 THEN concat('paciente', persona, '@ejemplo.invalid') END AS email,
  -- Corrección a propósito: 5 de cada 100 cambian de teléfono semanas después.
  IF(azar(concat('sin telefono', c)) < 0.04, NULL, CAST(900000000
    + IF(azar(concat('cambia', c)) < 0.05 AND dia_cambio < corte, 500000, 0) + persona AS STRING)) AS phone,
  1 AS country_id, 1 + persona % 6 AS department_id, 1 + persona % 6 AS province_id,
  1 + persona % 12 AS district_id, concat('CALLE INVENTADA ', 100 + persona % 900) AS address,
  azar(concat('baja', c)) >= 0.01 AS is_active, lima(alta, 500 + id % 400) AS created_at,
  IF(azar(concat('cambia', c)) < 0.05 AND dia_cambio < corte, lima(dia_cambio, 600), NULL) AS updated_at,
  usuario(21 + persona % 4) AS created_by,
  IF(azar(concat('cambia', c)) < 0.05 AND dia_cambio < corte, usuario(21), NULL) AS updated_by
FROM datos;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_country AS
SELECT * FROM VALUES (1, 'PER', 'PERU'), (2, 'ECU', 'ECUADOR'), (3, 'BOL', 'BOLIVIA')
  AS t(country_id, country_abbreviation, country_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_departments AS
SELECT * FROM VALUES (1, 'REGION ALFA'), (2, 'REGION BETA'), (3, 'REGION GAMMA'), (4, 'REGION DELTA'),
  (5, 'REGION OMEGA'), (6, 'REGION SIGMA') AS t(department_id, department_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_province AS
SELECT department_id AS province_id, replace(department_name, 'REGION', 'PROVINCIA') AS province_name, department_id
FROM origen_departments;

-- COMMAND ----------

-- El paciente usa el distrito 1 + n % 12, que cae en la provincia 1 + n % 6.
CREATE OR REPLACE TEMPORARY VIEW origen_district AS
SELECT n AS district_id, concat('DISTRITO ', n) AS district_name, 1 + (n - 1) % 6 AS province_id
FROM (SELECT explode(sequence(1, 12)) AS n);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_document_type AS
SELECT * FROM VALUES (1, 'DNI', 'DNI', 8), (2, 'CE', 'Carnet de Extranjería', 12), (3, 'PASS', 'Pasaporte', 12),
  (5, 'S/ DOCUMENTO', 'Sin Documento', NULL)
  AS t(document_type_id, document_type_abbreviation, document_type_name, length);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_ethnicity AS SELECT 1 AS ethnicity_id, 'NO INDICA' AS ethnicity_name;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_instruction_level AS
SELECT * FROM VALUES (1, 'Inicial'), (2, 'Primaria Completa'), (3, 'Primaria Incompleta'), (4, 'Secundaria Completa'),
  (5, 'Secundaria Incompleta'), (6, 'Superior Universitaria'), (7, 'Superior Universitaria Incompleta'),
  (8, 'Superior No Universitaria'), (9, 'Superior No Universitaria Incompleta')
  AS t(education_level_id, education_level_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_language AS
SELECT * FROM VALUES (1, 1, 'Castellano'), (2, 2, 'Quechua') AS t(language_id, language_code, language_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_marital_status AS
SELECT * FROM VALUES (1, 'Casado'), (2, 'Soltero'), (3, 'Conviviente'), (4, 'Viudo'), (5, 'Divorciado')
  AS t(marital_status_id, marital_status_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_occupation AS
SELECT * FROM VALUES (1, 'Comerciante'), (2, 'Docente'), (3, 'Agricultor'), (4, 'Estudiante'), (5, 'Conductor'),
  (6, 'Ama de casa'), (7, 'Ingeniero'), (8, 'Jubilado'), (9, 'Artesano'), (10, 'Oficinista')
  AS t(occupation_id, occupation_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_religion AS SELECT 1 AS religion_id, 'No indica' AS religion_name;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_sex AS
SELECT * FROM VALUES (1, 'Masculino'), (2, 'Femenino') AS t(sex_id, sex_name);
