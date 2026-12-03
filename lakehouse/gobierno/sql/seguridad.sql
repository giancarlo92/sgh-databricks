-- SGH · Seguridad
-- Roles, funciones de máscara y permisos de Gold. Lo ejecuta el job SGH - Seguridad en el SQL warehouse,
-- antes del pipeline de Gold, porque Gold declara sus máscaras con estas funciones.
--
-- Free Edition no tiene grupos de cuenta y Unity Catalog rechaza los grupos del workspace en un GRANT:
--   * quién tiene qué rol se guarda en gold.seguridad.usuarios y las funciones lo leen con current_user()
--   * Gold se comparte con `account users` y las máscaras deciden qué ve cada uno
--   * los grupos del workspace sgh_* solo dan acceso a los dashboards y sus miembros se manejan en Settings
-- Roles: administrador, gerencia, clinico, caja_farmacia y analista.

-- ============================================================================================================
-- Tabla de roles
-- ============================================================================================================

CREATE SCHEMA IF NOT EXISTS gold.seguridad
COMMENT 'Roles y funciones de máscara de SGH. No se comparte con nadie.';

CREATE TABLE IF NOT EXISTS gold.seguridad.usuarios (
  usuario STRING NOT NULL COMMENT 'Correo del usuario de Databricks',
  rol     STRING NOT NULL COMMENT 'administrador, gerencia, clinico, caja_farmacia o analista',
  nota    STRING          COMMENT 'Para qué se dio el rol'
)
COMMENT 'Un rol por usuario. Sin fila, el usuario no ve datos personales, nombres del personal ni montos.';

ALTER TABLE gold.seguridad.usuarios DROP CONSTRAINT IF EXISTS rol_valido;
ALTER TABLE gold.seguridad.usuarios ADD CONSTRAINT rol_valido
  CHECK (rol IN ('administrador', 'gerencia', 'clinico', 'caja_farmacia', 'analista'));

-- Quien ejecuta el job es el administrador: así el pipeline de Gold y las verificaciones ven todo.
MERGE INTO gold.seguridad.usuarios AS u
USING (SELECT current_user() AS usuario) AS yo
ON lower(u.usuario) = lower(yo.usuario)
WHEN NOT MATCHED THEN INSERT (usuario, rol, nota) VALUES (yo.usuario, 'administrador', 'Dueño del proyecto');

-- ============================================================================================================
-- Funciones auxiliares
-- ============================================================================================================

CREATE OR REPLACE FUNCTION gold.seguridad.rol()
RETURNS STRING
COMMENT 'Rol del usuario actual según gold.seguridad.usuarios. sin_rol si no tiene fila'
RETURN COALESCE(
  (SELECT max(rol) FROM gold.seguridad.usuarios WHERE lower(usuario) = lower(current_user())),
  'sin_rol'
);

CREATE OR REPLACE FUNCTION gold.seguridad.inicial(texto STRING)
RETURNS STRING
COMMENT 'Primera letra en mayúscula seguida de punto: Elena -> E.'
RETURN CASE WHEN NULLIF(TRIM(texto), '') IS NOT NULL THEN concat(upper(left(TRIM(texto), 1)), '.') END;

CREATE OR REPLACE FUNCTION gold.seguridad.iniciales_nombre(nombre STRING)
RETURNS STRING
COMMENT 'Iniciales de un nombre completo NOMBRES APELLIDOS: primer nombre y primer apellido (G. Z.)'
RETURN concat_ws(' ',
  gold.seguridad.inicial(element_at(filter(split(TRIM(nombre), ' '), w -> w <> ''), 1)),
  gold.seguridad.inicial(element_at(filter(split(TRIM(nombre), ' '), w -> w <> ''),
    IF(size(filter(split(TRIM(nombre), ' '), w -> w <> '')) >= 3, -2, -1))));

CREATE OR REPLACE FUNCTION gold.seguridad.categoria_cie10(codigo STRING)
RETURNS STRING
COMMENT 'Nombre de la categoría CIE-10 (3 primeros caracteres) de un diagnóstico'
RETURN COALESCE(
  (SELECT max(c.description) FROM silver.configuracion.cie10_catalog AS c WHERE c.code = left(codigo, 3)),
  concat('Categoría ', left(codigo, 3))
);

-- ============================================================================================================
-- Máscaras de pacientes (gold.admision.dim_paciente)
-- ============================================================================================================

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_paciente(
  paciente STRING, nombres STRING, apellidos STRING, afiliacion_id INT)
RETURNS STRING
COMMENT 'Nombre del paciente: completo, iniciales (G. Z.) o un código estable para analistas'
RETURN CASE gold.seguridad.rol()
  WHEN 'administrador' THEN paciente
  WHEN 'clinico'       THEN paciente
  WHEN 'gerencia'      THEN concat_ws(' ', gold.seguridad.inicial(nombres), gold.seguridad.inicial(apellidos))
  WHEN 'caja_farmacia' THEN concat_ws(' ', gold.seguridad.inicial(nombres), gold.seguridad.inicial(apellidos))
  WHEN 'analista'      THEN concat('Paciente ', upper(substr(sha2(CAST(afiliacion_id AS STRING), 256), 1, 6)))
END;

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_inicial(texto STRING)
RETURNS STRING
COMMENT 'Nombres o apellidos del paciente: completos o solo la inicial'
RETURN CASE gold.seguridad.rol()
  WHEN 'administrador' THEN texto
  WHEN 'clinico'       THEN texto
  WHEN 'gerencia'      THEN gold.seguridad.inicial(texto)
  WHEN 'caja_farmacia' THEN gold.seguridad.inicial(texto)
END;

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_documento(documento STRING)
RETURNS STRING
COMMENT 'Documento: completo o solo los 3 últimos caracteres'
RETURN CASE gold.seguridad.rol()
  WHEN 'administrador' THEN documento
  WHEN 'clinico'       THEN documento
  WHEN 'gerencia'      THEN concat(repeat('*', greatest(length(documento) - 3, 0)), right(documento, 3))
  WHEN 'caja_farmacia' THEN concat(repeat('*', greatest(length(documento) - 3, 0)), right(documento, 3))
END;

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_historia(numero_historia INT)
RETURNS INT
COMMENT 'Número de historia: visible salvo para analistas. Es interno y sirve para buscar al paciente'
RETURN CASE WHEN gold.seguridad.rol() IN ('administrador', 'clinico', 'gerencia', 'caja_farmacia')
            THEN numero_historia END;

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_telefono(telefono STRING)
RETURNS STRING
COMMENT 'Teléfono: completo, solo los 3 últimos dígitos u oculto'
RETURN CASE gold.seguridad.rol()
  WHEN 'administrador' THEN telefono
  WHEN 'clinico'       THEN telefono
  WHEN 'caja_farmacia' THEN
    CASE WHEN length(regexp_replace(telefono, '[^0-9]', '')) >= 3
         THEN concat('*** *** ', right(regexp_replace(telefono, '[^0-9]', ''), 3)) END
END;

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_email(email STRING)
RETURNS STRING
COMMENT 'Email: completo, primera letra y dominio (j***@ejemplo.com) u oculto'
RETURN CASE gold.seguridad.rol()
  WHEN 'administrador' THEN email
  WHEN 'clinico'       THEN email
  WHEN 'caja_farmacia' THEN
    CASE WHEN instr(email, '@') > 1 THEN concat(left(email, 1), '***', substr(email, instr(email, '@'))) END
END;

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_reservado(texto STRING)
RETURNS STRING
COMMENT 'Dirección u otro dato reservado: solo administrador y clínico'
RETURN CASE WHEN gold.seguridad.rol() IN ('administrador', 'clinico') THEN texto END;

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_nacimiento(fecha DATE)
RETURNS DATE
COMMENT 'Fecha de nacimiento: completa o el 1 de enero de su año'
RETURN CASE
  WHEN gold.seguridad.rol() IN ('administrador', 'clinico') THEN fecha
  WHEN gold.seguridad.rol() IN ('gerencia', 'caja_farmacia', 'analista') THEN make_date(year(fecha), 1, 1)
END;

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_nombre_completo(nombre STRING)
RETURNS STRING
COMMENT 'Nombre completo en un solo texto (NOMBRES APELLIDOS), como el comprador: completo, iniciales u oculto'
RETURN CASE gold.seguridad.rol()
  WHEN 'administrador' THEN nombre
  WHEN 'clinico'       THEN nombre
  WHEN 'gerencia'      THEN gold.seguridad.iniciales_nombre(nombre)
  WHEN 'caja_farmacia' THEN gold.seguridad.iniciales_nombre(nombre)
END;

-- ============================================================================================================
-- Máscara del personal (gold.personal.dim_profesional)
-- ============================================================================================================

-- Partes de un nombre: sus palabras, sin espacios de más.
CREATE OR REPLACE FUNCTION gold.seguridad.palabras(nombre STRING)
RETURNS ARRAY<STRING>
COMMENT 'Palabras de un nombre, en orden y sin espacios de más'
RETURN filter(split(TRIM(nombre), ' '), w -> w <> '');

-- El médico oftalmólogo lleva «Dr.», dos letras de su primer nombre y la inicial de su último apellido: así se
-- distinguen más médicos que con dos iniciales. La profesión es opcional: sin ella se muestran las iniciales.
CREATE OR REPLACE FUNCTION gold.seguridad.mascara_profesional(nombre STRING, profesion STRING DEFAULT NULL)
RETURNS STRING
COMMENT 'Nombre del personal: completo salvo para analistas, que ven Dr. Gi. Z. (oftalmólogos) o G. Z. (los demás)'
RETURN CASE
  WHEN gold.seguridad.rol() = 'sin_rol' THEN NULL
  WHEN gold.seguridad.rol() <> 'analista' THEN nombre
  WHEN lower(profesion) LIKE '%oftalm%' THEN concat('Dr. ', concat_ws(' ',
    concat(initcap(left(element_at(gold.seguridad.palabras(nombre), 1), 2)), '.'),
    gold.seguridad.inicial(element_at(gold.seguridad.palabras(nombre), -1))))
  ELSE concat_ws(' ',
    gold.seguridad.inicial(element_at(gold.seguridad.palabras(nombre), 1)),
    gold.seguridad.inicial(element_at(gold.seguridad.palabras(nombre), -1)))
END;

-- ============================================================================================================
-- Máscaras de diagnósticos (actividad clínica y cirugías)
-- ============================================================================================================

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_codigo_clinico(codigo STRING, tipo_actividad STRING)
RETURNS STRING
COMMENT 'Código de diagnóstico o procedimiento: completo, categoría CIE-10 u oculto. Recetas sin cambio'
RETURN CASE
  WHEN tipo_actividad NOT IN ('diagnostico', 'procedimiento') THEN codigo
  WHEN gold.seguridad.rol() IN ('administrador', 'clinico') THEN codigo
  WHEN gold.seguridad.rol() IN ('gerencia', 'analista')
    THEN IF(tipo_actividad = 'diagnostico', left(codigo, 3), codigo)
END;

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_descripcion_clinica(
  descripcion STRING, tipo_actividad STRING, codigo STRING)
RETURNS STRING
COMMENT 'Descripción de diagnóstico o procedimiento: completa, nombre de la categoría CIE-10 u oculta'
RETURN CASE
  WHEN tipo_actividad NOT IN ('diagnostico', 'procedimiento') THEN descripcion
  WHEN gold.seguridad.rol() IN ('administrador', 'clinico') THEN descripcion
  WHEN gold.seguridad.rol() IN ('gerencia', 'analista')
    THEN IF(tipo_actividad = 'diagnostico', gold.seguridad.categoria_cie10(codigo), descripcion)
END;

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_ojos_programados(
  ojos ARRAY<STRUCT<ojo_id: INT, ojo: STRING, diagnostico_codigo: STRING>>)
RETURNS ARRAY<STRUCT<ojo_id: INT, ojo: STRING, diagnostico_codigo: STRING>>
COMMENT 'Ojos programados: el diagnóstico completo, su categoría CIE-10 u oculto'
RETURN CASE
  WHEN gold.seguridad.rol() IN ('administrador', 'clinico') THEN ojos
  ELSE transform(ojos, o -> named_struct(
    'ojo_id', o.ojo_id,
    'ojo', o.ojo,
    'diagnostico_codigo',
      CASE WHEN gold.seguridad.rol() IN ('gerencia', 'analista') THEN left(o.diagnostico_codigo, 3) END))
END;

CREATE OR REPLACE FUNCTION gold.seguridad.mascara_diagnosticos_cirugia(
  diagnosticos ARRAY<STRUCT<detalle_id: INT, ojo_id: INT, ojo: STRING, diagnostico_codigo: STRING, orden: SMALLINT>>)
RETURNS ARRAY<STRUCT<detalle_id: INT, ojo_id: INT, ojo: STRING, diagnostico_codigo: STRING, orden: SMALLINT>>
COMMENT 'Diagnósticos de la cirugía: completos, su categoría CIE-10 u ocultos'
RETURN CASE
  WHEN gold.seguridad.rol() IN ('administrador', 'clinico') THEN diagnosticos
  ELSE transform(diagnosticos, d -> named_struct(
    'detalle_id', d.detalle_id,
    'ojo_id', d.ojo_id,
    'ojo', d.ojo,
    'diagnostico_codigo',
      CASE WHEN gold.seguridad.rol() IN ('gerencia', 'analista') THEN left(d.diagnostico_codigo, 3) END,
    'orden', d.orden))
END;

-- ============================================================================================================
-- Máscara del motivo de consulta (texto libre clasificado con AI Functions)
-- ============================================================================================================

-- El texto original usa mascara_reservado (solo administrador y clínico).
CREATE OR REPLACE FUNCTION gold.seguridad.mascara_motivo(valor STRING)
RETURNS STRING
COMMENT 'Lo que la IA saca del motivo de consulta (texto anonimizado, categoría, ojo, desde): oculto para caja_farmacia y sin rol'
RETURN CASE WHEN gold.seguridad.rol() IN ('administrador', 'clinico', 'gerencia', 'analista') THEN valor END;

-- ============================================================================================================
-- Filtros de filas
-- ============================================================================================================

CREATE OR REPLACE FUNCTION gold.seguridad.filtro_montos()
RETURNS BOOLEAN
COMMENT 'Caja y farmacia: las ven todos los roles salvo clínico y quien no tiene rol'
RETURN gold.seguridad.rol() IN ('administrador', 'gerencia', 'caja_farmacia', 'analista');

CREATE OR REPLACE FUNCTION gold.seguridad.filtro_pronosticos(serie STRING)
RETURNS BOOLEAN
COMMENT 'gold.predicciones: las series en soles (S/) solo para quien ve montos'
RETURN serie NOT LIKE '%(S/)%' OR gold.seguridad.filtro_montos();

-- ============================================================================================================
-- Permisos por capa
-- ============================================================================================================

-- Gold se lee esquema por esquema, sin seguridad. Las máscaras deciden qué ve cada uno.
CREATE SCHEMA IF NOT EXISTS gold.predicciones COMMENT 'Pronósticos de SGH a partir de Gold';
GRANT USE CATALOG ON CATALOG gold TO `account users`;
GRANT USE SCHEMA, SELECT ON SCHEMA gold.admision TO `account users`;
GRANT USE SCHEMA, SELECT ON SCHEMA gold.agendamiento_medico TO `account users`;
GRANT USE SCHEMA, SELECT ON SCHEMA gold.atenciones TO `account users`;
GRANT USE SCHEMA, SELECT ON SCHEMA gold.centro_quirurgico TO `account users`;
GRANT USE SCHEMA, SELECT ON SCHEMA gold.configuracion TO `account users`;
GRANT USE SCHEMA, SELECT ON SCHEMA gold.economia TO `account users`;
GRANT USE SCHEMA, SELECT ON SCHEMA gold.eventos TO `account users`;
GRANT USE SCHEMA, SELECT ON SCHEMA gold.farmacia TO `account users`;
GRANT USE SCHEMA, SELECT ON SCHEMA gold.personal TO `account users`;
GRANT USE SCHEMA, SELECT ON SCHEMA gold.predicciones TO `account users`;
REVOKE ALL PRIVILEGES ON SCHEMA gold.seguridad FROM `account users`;

-- Bronze y Silver no se comparten: solo los ve su dueño.
REVOKE ALL PRIVILEGES ON CATALOG bronze FROM `account users`;
REVOKE ALL PRIVILEGES ON CATALOG silver FROM `account users`;
