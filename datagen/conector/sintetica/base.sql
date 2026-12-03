-- Datos inventados de SGH · base común de los ocho módulos.
-- Nada sale de una base real: nombres, sedes, precios, citas y resultados se arman con listas fijas y con azar().
-- El azar es repetible: la misma clave da siempre el mismo número. Por eso dos lecturas del mismo día dan las mismas
-- filas y la segunda carga no trae cambios. Al avanzar el corte aparecen citas, pagos y correcciones nuevas.
--
-- fuente_sintetica.py crea antes la vista g_parametros (desde, corte): los hechos ocurren entre desde y el día
-- anterior a corte; la agenda llega 14 días más allá. Las horas se guardan en UTC, como en PostgreSQL.

CREATE OR REPLACE TEMPORARY FUNCTION azar(clave STRING) RETURNS DOUBLE
RETURN pmod(xxhash64(clave), 1000000) / 1000000.0;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY FUNCTION elegir(lista ARRAY<STRING>, clave STRING) RETURNS STRING
RETURN element_at(lista, CAST(FLOOR(azar(clave) * size(lista)) AS INT) + 1);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY FUNCTION usuario(numero INT) RETURNS STRING
RETURN regexp_replace(md5(concat('usuario inventado ', numero)), '^(.{8})(.{4})(.{4})(.{4})(.{12})$', '$1-$2-$3-$4-$5');

-- COMMAND ----------

-- Fecha y minutos de Lima llevados a UTC.
CREATE OR REPLACE TEMPORARY FUNCTION lima(fecha DATE, minutos INT) RETURNS TIMESTAMP
RETURN to_utc_timestamp(timestampadd(MINUTE, minutos, CAST(fecha AS TIMESTAMP)), 'America/Lima');

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY FUNCTION hora(minutos INT) RETURNS STRING
RETURN concat(lpad(CAST(minutos DIV 60 AS STRING), 2, '0'), ':', lpad(CAST(minutos % 60 AS STRING), 2, '0'), ':00');

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY FUNCTION nombre_mujer(clave STRING) RETURNS STRING
RETURN elegir(array('ALMA','BRISA','CELIA','DALIA','ELENA','FLORA','GILDA','HELENA','IRENE','JULIA','LAURA','MARTA',
  'NADIA','OLIVIA','PAULA','RITA','SARA','TERESA','VERA','ZOE'), clave);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY FUNCTION nombre_hombre(clave STRING) RETURNS STRING
RETURN elegir(array('ADAN','BRUNO','CESAR','DARIO','ELIAS','FABIO','GABRIEL','HUGO','IVAN','JORGE','LEON','MARIO',
  'NICOLAS','OSCAR','PABLO','RAUL','SIMON','TOMAS','VICTOR','WALTER'), clave);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY FUNCTION apellido(clave STRING) RETURNS STRING
RETURN elegir(array('ALAMO','BOSQUE','CAMPOS','DUNA','ESTRELLA','FARO','GLACIAR','HUERTA','ISLA','JARDIN','LAGUNA',
  'MONTE','NIEVES','OLIVO','PRADO','RIOS','SIERRA','TORRE','VALLE','ZARZA','ROBLE','PINO','CEDRO','LUNA'), clave);

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW g_sedes AS
SELECT * FROM VALUES
  (1, 'SEDE NORTE'), (2, 'SEDE CENTRO'), (3, 'SEDE SUR'), (4, 'SEDE LAGO') AS s(sede, nombre);

-- COMMAND ----------

-- tipo: consulta (pasa por triaje y consulta), examen (solo se cobra) o cirugia.
CREATE OR REPLACE TEMPORARY VIEW g_especialidades AS
SELECT * FROM VALUES
  (1, 'CONSULTA OFTALMOLOGICA GENERAL', 1, 15, 'consulta', 60),
  (2, 'CONSULTA RETINA', 1, 20, 'consulta', 90),
  (3, 'CONSULTA OFTALMOLOGIA PEDIATRICA', 1, 15, 'consulta', 70),
  (4, 'CONSULTA OCULOPLASTICA', 1, 20, 'consulta', 90),
  (5, 'CAMPIMETRIA', 2, 20, 'examen', 110),
  (6, 'CIRUGIAS Y PROCEDIMIENTOS', 3, 40, 'cirugia', 1500),
  (7, 'TOMOGRAFIA OCULAR', 2, 15, 'examen', 160),
  (8, 'BIOMETRIA OPTICA', 2, 15, 'examen', 120),
  (9, 'ECOGRAFIA OCULAR', 2, 15, 'examen', 100),
  (10, 'REFRACCION', 2, 15, 'examen', 40)
  AS e(especialidad, nombre, departamento, minutos, tipo, precio);

-- COMMAND ----------

-- Personal: 1 a 14 médicos oftalmólogos, 15 a 20 cajeros, 21 a 24 admisión, 25 a 28 optómetros, 29 a 32 farmacia y 33
-- el administrador. Cada médico tiene su sede y su especialidad principal.
CREATE OR REPLACE TEMPORARY VIEW g_personal AS
SELECT numero, usuario(numero) AS id, numero % 2 = 1 AS es_mujer,
  IF(numero % 2 = 1, nombre_mujer(concat('personal', numero)), nombre_hombre(concat('personal', numero))) AS nombre,
  concat(apellido(concat('paterno personal', numero)), ' ', apellido(concat('materno personal', numero))) AS apellidos,
  CASE WHEN numero <= 14 THEN 2 WHEN numero <= 20 THEN 4 WHEN numero <= 24 THEN 5 WHEN numero <= 28 THEN 7
    WHEN numero <= 32 THEN 8 ELSE 1 END AS rol,
  (numero - 1) % 4 + 1 AS sede,
  CASE WHEN numero <= 7 THEN 1 WHEN numero <= 10 THEN 2 WHEN numero = 11 THEN 3 WHEN numero = 12 THEN 4
    WHEN numero <= 14 THEN 6 END AS especialidad
FROM (SELECT explode(sequence(1, 33)) AS numero);

-- COMMAND ----------

-- 300 pacientes de antes y 15 nuevos por día.
CREATE OR REPLACE TEMPORARY VIEW g_pacientes AS
WITH numerados AS (
  SELECT p.desde, p.corte, explode(sequence(1, 300 + 15 * datediff(p.corte, p.desde))) AS id FROM g_parametros AS p
)
SELECT id, corte, azar(concat('sexo', id)) < 0.55 AS es_mujer,
  CASE WHEN id <= 300 THEN date_sub(desde, 1 + id % 60) ELSE date_add(desde, CAST((id - 301) DIV 15 AS INT)) END AS alta
FROM numerados;

-- COMMAND ----------

-- Horario de los médicos: de lunes a sábado, en la mañana (9:00) o la tarde (15:00), publicado 15 días antes.
CREATE OR REPLACE TEMPORARY VIEW g_bloques AS
WITH dias AS (
  SELECT p.desde, p.corte, explode(sequence(p.desde, date_add(p.corte, 14))) AS fecha FROM g_parametros AS p
), turnos AS (
  SELECT d.*, m.numero AS medico, m.id AS medico_id, m.sede, m.especialidad AS principal,
    datediff(d.fecha, d.desde) AS dia, concat('bloque', datediff(d.fecha, d.desde), '-', m.numero) AS clave
  FROM dias AS d CROSS JOIN g_personal AS m
  WHERE m.numero <= 14 AND weekday(d.fecha) < 6
    AND date_format(d.fecha, 'MM-dd') NOT IN ('01-01', '05-01', '07-28', '07-29', '08-30', '10-08', '11-01', '12-08', '12-25')
)
SELECT dia * 100 + medico AS bloque, dia, fecha, desde, corte, medico, medico_id, sede,
  IF(principal <> 6 AND azar(concat('examen', clave)) < 0.25,
     element_at(array(5, 7, 8, 9, 10), CAST(FLOOR(azar(concat('cual', clave)) * 5) AS INT) + 1), principal) AS especialidad,
  IF(azar(concat('turno', clave)) < 0.6, 540, 900) AS inicio, date_sub(fecha, 15) AS publicado
FROM turnos
WHERE azar(clave) < IF(weekday(fecha) = 5, 0.35, 0.6) AND date_sub(fecha, 15) < corte;

-- COMMAND ----------

-- Una fila por cita. La reserva se hace hasta 10 días antes; 2 de cada 100 llegan con dos días de atraso.
CREATE OR REPLACE TEMPORARY VIEW g_citas AS
WITH cupos AS (
  SELECT b.*, e.minutos, e.tipo, e.precio, explode(sequence(1, CAST(240 DIV e.minutos AS INT))) AS cupo
  FROM g_bloques AS b JOIN g_especialidades AS e USING (especialidad)
), reservas AS (
  SELECT *, bloque * 50 + cupo AS cita, concat('cita', bloque, '-', cupo) AS clave,
    inicio + (cupo - 1) * minutos AS comienza,
    date_sub(fecha, CAST(FLOOR(pow(azar(concat('antes', bloque, '-', cupo)), 2) * 11) AS INT)) AS reserva
  FROM cupos
  WHERE azar(concat('ocupado', bloque, '-', cupo))
    < 0.42 + 0.08 * sin(dia / 14.0) + CASE WHEN weekday(fecha) IN (0, 5) THEN 0.1 ELSE 0 END
), resultado AS (
  SELECT *, azar(concat('fin', clave)) AS suerte,
    1 + CAST(FLOOR(pow(azar(concat('paciente', clave)), 0.6)
      * (300 + 15 * greatest(0, datediff(reserva, desde)))) AS INT) AS paciente
  FROM reservas
  WHERE IF(azar(concat('tarde', clave)) < 0.02, date_add(reserva, 2), reserva) < corte
)
SELECT *, fecha < corte AS paso,
  IF(reserva = fecha, comienza - 60, 480 + CAST(azar(concat('hora', clave)) * 600 AS INT)) AS minuto_reserva,
  -- 6 de cada 100 se cancelan el día anterior (o el mismo día si se reservaron ese día).
  suerte < 0.06 AND greatest(reserva, date_sub(fecha, 1)) < corte AS cancelada,
  greatest(reserva, date_sub(fecha, 1)) AS dia_cancelacion,
  suerte >= 0.06 AND suerte < 0.09 AND reserva < fecha AS reprogramada,
  fecha < corte AND suerte >= 0.18 AS vino,
  -- Los que faltaron: 1 de cada 10 había pagado al reservar.
  fecha < corte AND (suerte >= 0.18 OR (suerte >= 0.06 AND azar(concat('adelanto', clave)) < 0.1)) AS pago
FROM resultado;

-- COMMAND ----------

-- Encuentro clínico de las consultas a las que el paciente vino: 3 atendido, 2 solo triaje, 4 solo refracción.
CREATE OR REPLACE TEMPORARY VIEW g_encuentros AS
SELECT c.*,
  CASE WHEN azar(concat('estado', clave)) < 0.88 THEN 3 WHEN azar(concat('estado', clave)) < 0.94 THEN 2 ELSE 4 END AS estado,
  azar(concat('sin triaje', clave)) < 0.06 AS sin_triaje,
  azar(concat('refraccion', clave)) < 0.45 AS con_refraccion,
  -- Error a propósito: en 1 de cada 100 el triaje quedó después de la consulta.
  IF(azar(concat('orden', clave)) < 0.01, comienza + 45, comienza - 10) AS minuto_triaje,
  comienza + 2 AS minuto_refraccion, comienza + 8 + CAST(azar(concat('demora', clave)) * 25 AS INT) AS minuto_consulta,
  element_at(array('H52.1', 'H52.0', 'H52.2', 'H10.1', 'H04.1', 'H25.9', 'H40.1', 'H11.0', 'H36.0', 'H00.1'),
    CAST(FLOOR(pow(azar(concat('diagnostico', clave)), 1.4) * 10) AS INT) + 1) AS diagnostico,
  elegir(array('OD', 'OI'), concat('ojo', clave)) AS ojo
FROM g_citas AS c
WHERE c.vino AND c.tipo = 'consulta';

-- COMMAND ----------

-- Productos inventados: gotas, insumos y monturas.
CREATE OR REPLACE TEMPORARY VIEW g_productos AS
SELECT numero AS producto, concat('P', lpad(CAST(numero AS STRING), 4, '0')) AS codigo,
  CASE WHEN numero <= 40 THEN 1 WHEN numero <= 60 THEN 2 ELSE 3 END AS tipo,
  CASE WHEN numero <= 40 THEN concat(elegir(array('LAGRIMA ARTIFICIAL', 'GOTA LUBRICANTE', 'GOTA ANTIALERGICA',
         'GOTA PARA LA PRESION', 'UNGUENTO OFTALMICO', 'GOTA ANTIINFLAMATORIA'), concat('gota', numero)), ' ', numero)
    WHEN numero <= 60 THEN concat(elegir(array('SOLUCION LIMPIADORA', 'PARCHE OCULAR', 'PAÑO DE LIMPIEZA', 'ESTUCHE'),
         concat('insumo', numero)), ' ', numero)
    ELSE concat('MONTURA MODELO ', numero) END AS nombre,
  CASE WHEN numero <= 40 THEN 'FRASCO 10 ML' ELSE 'UNIDAD' END AS presentacion,
  CAST(CASE WHEN numero <= 40 THEN 15 + azar(concat('precio', numero)) * 70
    WHEN numero <= 60 THEN 5 + azar(concat('precio', numero)) * 25
    ELSE 90 + azar(concat('precio', numero)) * 260 END AS DECIMAL(10, 2)) AS precio
FROM (SELECT explode(sequence(1, 90)) AS numero);

-- COMMAND ----------

-- Recetas (4 de cada 10 consultas terminadas) y sus líneas.
CREATE OR REPLACE TEMPORARY VIEW g_recetas AS
SELECT *, 1 + CAST(FLOOR(azar(concat('lineas', clave)) * 3) AS INT) AS lineas
FROM g_encuentros
WHERE estado = 3 AND azar(concat('receta', clave)) < 0.4;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW g_recetas_lineas AS
SELECT r.cita, r.clave, r.fecha, r.minuto_consulta, r.medico_id, i.item, r.cita * 10 + i.item AS linea,
  1 + CAST(FLOOR(azar(concat('producto cita', r.cita, '-', i.item)) * 40) AS INT) AS producto,
  1 + CAST(FLOOR(azar(concat('cantidad cita', r.cita, '-', i.item)) * 2) AS INT) AS cantidad
FROM g_recetas AS r LATERAL VIEW explode(sequence(1, r.lineas)) i AS item;

-- COMMAND ----------

-- Ventas de farmacia: 6 de cada 10 recetas, en la sede de la cita, y hasta 4 ventas al día por sede a personas de fuera.
-- estado: 1 cobrada, 3 anulada, 4 pendiente de cobro.
CREATE OR REPLACE TEMPORARY VIEW g_ventas AS
WITH dias AS (
  SELECT p.desde, explode(sequence(p.desde, date_sub(p.corte, 1))) AS fecha FROM g_parametros AS p
), externas AS (
  SELECT d.fecha, datediff(d.fecha, d.desde) AS dia, s.sede, explode(sequence(1, 4)) AS n
  FROM dias AS d CROSS JOIN g_sedes AS s WHERE weekday(d.fecha) < 6
), todas AS (
  SELECT cita AS venta, concat('venta', cita) AS clave, fecha, minuto_consulta + 25 AS minuto, sede, paciente, cita AS cuenta,
    medico_id, 2 AS tipo, lineas
  FROM g_recetas WHERE azar(concat('compra', clave)) < 0.6
  UNION ALL
  SELECT 50000000 + dia * 1000 + sede * 100 + n, concat('externa', dia, '-', sede, '-', n), fecha,
    560 + CAST(azar(concat('hora', dia, '-', sede, '-', n)) * 560 AS INT), sede, NULL, NULL, NULL, 1,
    1 + CAST(FLOOR(azar(concat('lineas', dia, '-', sede, '-', n)) * 2) AS INT)
  FROM externas WHERE azar(concat('externa', dia, '-', sede, '-', n)) < 0.55
)
SELECT *, CASE WHEN azar(concat('estado', clave)) < 0.88 THEN 1 WHEN azar(concat('estado', clave)) < 0.91 THEN 3
  ELSE 4 END AS estado
FROM todas;

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW g_ventas_lineas AS
WITH lineas AS (
  SELECT v.*, i.item, v.venta * 10 + i.item AS linea,
    -- La venta con receta lleva los mismos productos y cantidades de la receta.
    CASE WHEN v.tipo = 2 THEN 1 + CAST(FLOOR(azar(concat('producto cita', v.venta, '-', i.item)) * 40) AS INT)
      ELSE 1 + CAST(FLOOR(azar(concat('producto', v.clave, '-', i.item)) * 90) AS INT) END AS producto,
    CASE WHEN v.tipo = 2 THEN 1 + CAST(FLOOR(azar(concat('cantidad cita', v.venta, '-', i.item)) * 2) AS INT)
      ELSE 1 END AS cantidad
  FROM g_ventas AS v LATERAL VIEW explode(sequence(1, v.lineas)) i AS item
)
SELECT l.*, p.precio, p.nombre, p.codigo, p.presentacion, CAST(p.precio * l.cantidad AS DECIMAL(12, 2)) AS total
FROM lineas AS l JOIN g_productos AS p USING (producto);

-- COMMAND ----------

-- Entradas de almacén: un inventario inicial y compras cada dos semanas, por sede y producto. Cada entrada es un lote.
CREATE OR REPLACE TEMPORARY VIEW g_entradas AS
WITH fechas AS (
  SELECT explode(sequence(p.desde, date_sub(p.corte, 1), INTERVAL 14 DAYS)) AS fecha, p.desde FROM g_parametros AS p
)
SELECT f.fecha, datediff(f.fecha, f.desde) AS dia, s.sede, p.producto, p.codigo, p.presentacion, p.precio,
  90000000 + datediff(f.fecha, f.desde) * 100 + s.sede AS movimiento,
  900000000 + (datediff(f.fecha, f.desde) * 10 + s.sede) * 1000 + p.producto AS linea,
  IF(f.fecha = f.desde, 40, 8)
    + CAST(azar(concat('entra', datediff(f.fecha, f.desde), '-', s.sede, '-', p.producto)) * 30 AS INT) AS cantidad,
  concat('L', lpad(CAST(p.producto AS STRING), 3, '0'), '-', datediff(f.fecha, f.desde)) AS lote,
  -- Unos pocos lotes vencen pronto, para que haya alertas.
  date_add(f.desde, IF(azar(concat('vence', p.producto, '-', datediff(f.fecha, f.desde))) < 0.08, 120, 400)
    + CAST(azar(concat('dias', p.producto, '-', datediff(f.fecha, f.desde))) * 300 AS INT)) AS vence
FROM fechas AS f CROSS JOIN g_sedes AS s CROSS JOIN g_productos AS p
WHERE f.fecha = f.desde OR azar(concat('compra', datediff(f.fecha, f.desde), '-', s.sede, '-', p.producto)) < 0.35;
