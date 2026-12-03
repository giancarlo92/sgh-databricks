-- Tablas de resultado del job SGH - Pronósticos. Corre antes del notebook, que solo anexa filas.
-- Las series en soles se filtran por rol con gold.seguridad.filtro_pronosticos (job SGH - Seguridad).

CREATE SCHEMA IF NOT EXISTS gold.predicciones COMMENT 'Pronósticos de SGH a partir de Gold';

CREATE TABLE IF NOT EXISTS gold.predicciones.pronosticos (
  serie          STRING    COMMENT 'Atenciones, Citas, Recaudación (S/), Unidades vendidas o Importe vendido (S/)',
  sede           STRING    COMMENT 'Sede o Todas. Las ventas de farmacia solo tienen Todas',
  fecha          DATE      COMMENT 'Día de la serie',
  tipo           STRING    COMMENT 'Real, Pronóstico o Prueba (lo que el modelo habría dicho desde origen)',
  valor          DOUBLE    COMMENT 'Valor real o pronosticado del día',
  minimo         DOUBLE    COMMENT 'Mínimo probable del pronóstico',
  maximo         DOUBLE    COMMENT 'Máximo probable del pronóstico',
  modelo         STRING    COMMENT 'Modelo que hizo el pronóstico o la prueba',
  horizonte_dias INT       COMMENT 'Días desde el corte (o desde origen en la prueba)',
  fecha_corte    DATE      COMMENT 'Último día con datos usado para pronosticar',
  generado_en    TIMESTAMP COMMENT 'Ejecución del job. Los dashboards leen la última',
  origen         DATE      COMMENT 'Último día de historia de la prueba frente a lo real'
)
COMMENT 'Serie real, pronóstico de 3 meses y prueba frente a lo real, por ejecución'
WITH ROW FILTER gold.seguridad.filtro_pronosticos ON (serie);

CREATE TABLE IF NOT EXISTS gold.predicciones.evaluacion (
  serie             STRING    COMMENT 'Serie pronosticada',
  sede              STRING    COMMENT 'Sede o Todas',
  modelo            STRING    COMMENT 'Modelo del torneo',
  mae               DOUBLE    COMMENT 'Sin uso desde el torneo de 3 meses. Se conserva por las ejecuciones previas',
  wape              DOUBLE    COMMENT 'Error día a día en el torneo (WAPE)',
  error_total_medio DOUBLE    COMMENT 'Error medio de los meses medidos (1er a 3er mes): en la prueba Meses reales decide el ganador',
  origenes          INT       COMMENT 'Fechas pasadas desde las que se simuló',
  elegido           BOOLEAN   COMMENT 'Ganador de la serie. Solo en la prueba Meses reales',
  total_pronostico  DOUBLE    COMMENT 'Total pronosticado del ganador',
  total_minimo      DOUBLE    COMMENT 'Mínimo probable del total',
  total_maximo      DOUBLE    COMMENT 'Máximo probable del total',
  fecha_corte       DATE      COMMENT 'Último día con datos',
  generado_en       TIMESTAMP COMMENT 'Ejecución del job',
  confiabilidad     STRING    COMMENT 'Alta (hasta 15 %), Media (hasta 30 %) o Baja',
  error_mes1        DOUBLE    COMMENT 'Error del total de las semanas 1 a 4: suma de diferencias absolutas entre suma de lo real',
  error_mes2        DOUBLE    COMMENT 'Error del total de las semanas 5 a 8, igual que error_mes1',
  error_mes3        DOUBLE    COMMENT 'Error del total de las semanas 9 a 12, igual que error_mes1',
  prueba            STRING    COMMENT 'Meses reales (decide), Con historia generada o Año generado. Vacía en ejecuciones previas'
)
COMMENT 'Resultado del torneo de modelos por serie y ejecución'
WITH ROW FILTER gold.seguridad.filtro_pronosticos ON (serie);

-- Para tablas creadas antes de tener filtro.
ALTER TABLE gold.predicciones.pronosticos SET ROW FILTER gold.seguridad.filtro_pronosticos ON (serie);
ALTER TABLE gold.predicciones.evaluacion SET ROW FILTER gold.seguridad.filtro_pronosticos ON (serie);

-- Columnas del torneo de 3 meses, para la tabla creada antes. ALTER TABLE no acepta IF NOT EXISTS al agregar
-- columnas: se arma la sentencia según information_schema y solo se ejecuta si faltan. Los comentarios van
-- después, con ALTER COLUMN.
DECLARE OR REPLACE VARIABLE columnas_nuevas STRING;
SET VAR columnas_nuevas = (
  SELECT IF(COUNT(*) = 0,
            'ALTER TABLE gold.predicciones.evaluacion ADD COLUMNS (error_mes3 DOUBLE, prueba STRING)',
            'SELECT 1')
  FROM gold.information_schema.columns
  WHERE table_schema = 'predicciones' AND table_name = 'evaluacion' AND column_name = 'prueba'
);
EXECUTE IMMEDIATE columnas_nuevas;
ALTER TABLE gold.predicciones.evaluacion ALTER COLUMN error_total_medio COMMENT 'Error medio de los meses medidos (1er a 3er mes): en la prueba Meses reales decide el ganador';
ALTER TABLE gold.predicciones.evaluacion ALTER COLUMN elegido COMMENT 'Ganador de la serie. Solo en la prueba Meses reales';
ALTER TABLE gold.predicciones.evaluacion ALTER COLUMN error_mes1 COMMENT 'Error del total de las semanas 1 a 4: suma de diferencias absolutas entre suma de lo real';
ALTER TABLE gold.predicciones.evaluacion ALTER COLUMN error_mes2 COMMENT 'Error del total de las semanas 5 a 8, igual que error_mes1';
ALTER TABLE gold.predicciones.evaluacion ALTER COLUMN error_mes3 COMMENT 'Error del total de las semanas 9 a 12, igual que error_mes1';
ALTER TABLE gold.predicciones.evaluacion ALTER COLUMN prueba COMMENT 'Meses reales (decide), Con historia generada o Año generado. Vacía en ejecuciones previas';
