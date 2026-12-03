-- Personal inventado.
CREATE OR REPLACE TEMPORARY VIEW origen_profession AS
SELECT * FROM VALUES (13, 'MEDICO OFTALMOLOGO', 2), (40, 'OPTOMETRA', 10), (41, 'QUIMICO FARMACEUTICO', 3), (42, 'ADMINISTRATIVO', 1)
  AS t(profession_id, profession_name, college_id);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_professional_college AS
SELECT * FROM VALUES (1, 'PERSONAL DE SALUD SIN COLEGIATURA'), (2, 'COLEGIO MEDICO'), (3, 'COLEGIO QUIMICO FARMACEUTICO'),
  (10, 'COLEGIO TECNOLOGO MEDICO') AS t(college_id, college_name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_roles AS
SELECT * FROM VALUES (1, 'Super usuario'), (2, 'Médico'), (3, 'Administrador'), (4, 'Cajero'), (5, 'Admision'),
  (7, 'Optómetro'), (8, 'Asesora de optica') AS t(id, name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_user_details AS
SELECT id, nombre AS name, apellidos AS last_name, CAST(910000000 + numero AS STRING) AS phone, rol AS rol_id,
  date_sub(DATE'1995-01-01', CAST(azar(concat('edad personal', numero)) * 9000 AS INT)) AS birthdate,
  CASE rol WHEN 2 THEN 13 WHEN 7 THEN 40 WHEN 8 THEN 41 ELSE 42 END AS profession_id,
  IF(rol = 2, CAST(90000 + numero AS STRING), NULL) AS cmp, IF(rol = 2, CAST(80000 + numero AS STRING), NULL) AS rne,
  CASE rol WHEN 2 THEN 2 WHEN 7 THEN 10 WHEN 8 THEN 3 ELSE 1 END AS college_id,
  1 AS document_type_id, CAST(60000000 + numero AS STRING) AS document,
  concat(nombre, ' ', apellidos) AS signature_name, IF(es_mujer, 2, 1) AS sex_id, true AS is_active
FROM g_personal;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_user_clinical_specialties AS
SELECT numero * 100 + especialidad AS id, id AS user_id, especialidad AS clinical_specialty_id
FROM (
  SELECT numero, id, explode(IF(especialidad = 6, array(6), array(especialidad, 5, 7, 8, 9, 10))) AS especialidad
  FROM g_personal WHERE numero <= 14
);
