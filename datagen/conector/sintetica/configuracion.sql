-- Configuración inventada: sedes, especialidades, servicios, precios y códigos de diagnóstico.
CREATE OR REPLACE TEMPORARY VIEW origen_branch AS
SELECT sede AS id, nombre AS name, concat('AVENIDA INVENTADA ', sede, '00') AS address, 'CIUDAD INVENTADA' AS city,
  'REGION ALFA' AS region, 'PERU' AS country, sede AS sort_order FROM g_sedes;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_cie10_catalog AS
SELECT code, description, lower(description) AS description_normalized FROM VALUES
  ('H00', 'ORZUELO Y CALACIO'), ('H00.1', 'CALACIO'), ('H04', 'TRASTORNOS DEL APARATO LAGRIMAL'),
  ('H04.1', 'OTROS TRASTORNOS DE LA GLANDULA LAGRIMAL'), ('H10', 'CONJUNTIVITIS'),
  ('H10.1', 'CONJUNTIVITIS ATOPICA AGUDA'), ('H11', 'OTROS TRASTORNOS DE LA CONJUNTIVA'), ('H11.0', 'PTERIGION'),
  ('H25', 'CATARATA SENIL'), ('H25.9', 'CATARATA SENIL, NO ESPECIFICADA'), ('H36', 'TRASTORNOS DE LA RETINA'),
  ('H36.0', 'RETINOPATIA DIABETICA'), ('H40', 'GLAUCOMA'), ('H40.1', 'GLAUCOMA PRIMARIO DE ANGULO ABIERTO'),
  ('H52', 'TRASTORNOS DE LA ACOMODACION Y DE LA REFRACCION'), ('H52.0', 'HIPERMETROPIA'), ('H52.1', 'MIOPIA'),
  ('H52.2', 'ASTIGMATISMO') AS t(code, description);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_cie10_clinical_ophthalmological AS
SELECT * FROM origen_cie10_catalog WHERE length(code) > 3;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_clinical_departments AS
SELECT * FROM VALUES (1, 'C.O.', 'CONSULTA OFTALMOLOGICA'), (2, 'A.D.', 'APOYO AL DIAGNOSTICO'), (3, 'S.P.', 'CIRUGIAS Y PROCEDIMIENTOS')
  AS t(id, code, name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_clinical_specialties AS
SELECT especialidad AS id, nombre AS name, departamento AS clinical_department_id, minutos AS avg_attention_time
FROM g_especialidades;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_clinical_offices AS
SELECT especialidad AS id, concat('C', lpad(CAST(especialidad AS STRING), 2, '0')) AS code, concat('CONSULTORIO ', especialidad) AS name,
  especialidad AS clinical_specialty_id, especialidad AS service_catalog_id FROM g_especialidades;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_clinical_shifts AS
SELECT * FROM VALUES (1, 1, 'T01', 'TURNO MAÑANA', '09:00:00', '13:00:00', 1), (2, 1, 'T02', 'TURNO TARDE', '15:00:00', '19:00:00', 2)
  AS t(id, clinical_department_id, code, name, start_time, end_time, period_id);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_cost_center AS
SELECT * FROM VALUES (1, 'Consulta Externa'), (2, 'Farmacia / Óptica'), (6, 'Imágenes'), (7, 'Cirugías y Procedimientos') AS t(id, name);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_financing_sources AS SELECT 1 AS id, 'CLINICA INVENTADA' AS name;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_product_plan AS
SELECT 1 AS id, 'PLAN PARTICULAR' AS name, 1 AS payment_type_id, 4 AS voucher_type_id;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_financing_source_rates AS
SELECT 1 AS id, 1 AS financing_source_id, 1 AS product_plan_id;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_procedure_catalog AS
SELECT code, description, lower(description) AS description_normalized FROM VALUES
  ('X0001', 'LAVADO DE VIA LAGRIMAL'), ('X0002', 'RETIRO DE CUERPO EXTRAÑO'), ('X0003', 'TOMA DE PRESION OCULAR'),
  ('X0004', 'FONDO DE OJO CON DILATACION') AS t(code, description);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW origen_service_catalog AS
SELECT especialidad AS id, concat('S', lpad(CAST(especialidad AS STRING), 4, '0')) AS code, nombre AS name,
  CASE tipo WHEN 'consulta' THEN 1 WHEN 'examen' THEN 6 ELSE 7 END AS cost_center_id, tipo = 'cirugia' AS is_surgical_procedure
FROM g_especialidades
UNION ALL SELECT 11, 'S0011', 'CIRUGIA DE CATARATA', 7, true
UNION ALL SELECT 12, 'S0012', 'CIRUGIA DE PTERIGION', 7, true;

-- COMMAND ----------

-- Corrección a propósito: a los 60 días la tomografía sube de precio.
CREATE OR REPLACE TEMPORARY VIEW origen_service_catalog_product_plan AS
SELECT especialidad AS id, especialidad AS service_catalog_id, 1 AS product_plan_id,
  CAST(precio + IF(especialidad = 7 AND date_add(p.desde, 60) < p.corte, 20, 0) AS DECIMAL(10, 2)) AS price,
  IF(especialidad = 7 AND date_add(p.desde, 60) < p.corte, lima(date_add(p.desde, 60), 600), NULL) AS updated_at
FROM g_especialidades CROSS JOIN g_parametros AS p;
