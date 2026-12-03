-- Consultas del dashboard pronosticos. Cada una empieza con '-- @dataset <nombre>: <título>'.
-- Con confianza Baja (error de más de 30 % en el torneo), los gráficos muestran solo los meses reales completos.

-- @dataset ds_atenciones_confianza: Atenciones · confianza
-- Confianza del pronóstico: sale del error del modelo ganador en el torneo.
SELECT CASE confiabilidad WHEN 'Alta' THEN '🟢 Alta' WHEN 'Media' THEN '🟡 Media' ELSE '🔴 Baja: solo lo real' END
         AS confianza
FROM gold.predicciones.evaluacion
WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
  AND serie = 'Atenciones' AND sede = :sede

-- @dataset ds_atenciones_meses: Atenciones · por mes
-- Meses completos: lo real. Desde el mes del corte: lo real del mes y lo esperado, apilados.
-- Con confianza Baja: solo los meses reales completos.
WITH baja AS (
  SELECT COUNT_IF(confiabilidad = 'Baja') > 0 AS es_baja FROM gold.predicciones.evaluacion
  WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
    AND serie = 'Atenciones' AND sede = :sede
),
m AS (
  SELECT date_trunc('MONTH', fecha) AS mes,
         SUM(IF(tipo = 'Real', valor, 0)) AS real, SUM(IF(tipo = 'Pronóstico', valor, 0)) AS esperado,
         COUNT_IF(tipo = 'Real') AS dias_real, COUNT_IF(tipo = 'Pronóstico') AS dias_pron
  FROM gold.predicciones.pronosticos WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.pronosticos) AND serie = 'Atenciones' AND sede = :sede AND tipo IN ('Real', 'Pronóstico')
  GROUP BY 1
)
SELECT mes, 'Real' AS tipo, real AS valor FROM m CROSS JOIN baja
WHERE real > 0 AND ((dias_pron > 0 AND NOT es_baja) OR dias_real = day(last_day(mes)))
UNION ALL
SELECT mes, 'Esperado', esperado FROM m CROSS JOIN baja WHERE dias_pron > 0 AND NOT es_baja

-- @dataset ds_atenciones_rango: Atenciones · rango
-- Por mes desde el mes del corte: mínimo, esperado y máximo (el mes en curso incluye lo real).
-- Con confianza Baja no devuelve filas.
WITH baja AS (
  SELECT COUNT_IF(confiabilidad = 'Baja') > 0 AS es_baja FROM gold.predicciones.evaluacion
  WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
    AND serie = 'Atenciones' AND sede = :sede
),
m AS (
  SELECT date_trunc('MONTH', fecha) AS mes,
         SUM(IF(tipo = 'Real', valor, 0)) AS real, SUM(IF(tipo = 'Pronóstico', valor, 0)) AS esperado,
         SUM(IF(tipo = 'Pronóstico', minimo, 0)) AS minimo, SUM(IF(tipo = 'Pronóstico', maximo, 0)) AS maximo,
         COUNT_IF(tipo = 'Pronóstico') AS dias_pron
  FROM gold.predicciones.pronosticos WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.pronosticos) AND serie = 'Atenciones' AND sede = :sede AND tipo IN ('Real', 'Pronóstico')
  GROUP BY 1
)
-- Los espacios iniciales ordenan la leyenda: Mínimo, Esperado, Máximo.
SELECT mes, l.nivel, real + CASE l.nivel WHEN '  Mínimo' THEN minimo WHEN ' Esperado' THEN esperado
                                 ELSE maximo END AS valor
FROM m CROSS JOIN baja CROSS JOIN (VALUES ('  Mínimo'), (' Esperado'), ('Máximo')) AS l(nivel)
WHERE dias_pron > 0 AND NOT es_baja

-- @dataset ds_citas_confianza: Citas · confianza
-- Confianza del pronóstico: sale del error del modelo ganador en el torneo.
SELECT CASE confiabilidad WHEN 'Alta' THEN '🟢 Alta' WHEN 'Media' THEN '🟡 Media' ELSE '🔴 Baja: solo lo real' END
         AS confianza
FROM gold.predicciones.evaluacion
WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
  AND serie = 'Citas' AND sede = :sede

-- @dataset ds_citas_meses: Citas · por mes
-- Meses completos: lo real. Desde el mes del corte: lo real del mes y lo esperado, apilados.
-- Con confianza Baja: solo los meses reales completos.
WITH baja AS (
  SELECT COUNT_IF(confiabilidad = 'Baja') > 0 AS es_baja FROM gold.predicciones.evaluacion
  WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
    AND serie = 'Citas' AND sede = :sede
),
m AS (
  SELECT date_trunc('MONTH', fecha) AS mes,
         SUM(IF(tipo = 'Real', valor, 0)) AS real, SUM(IF(tipo = 'Pronóstico', valor, 0)) AS esperado,
         COUNT_IF(tipo = 'Real') AS dias_real, COUNT_IF(tipo = 'Pronóstico') AS dias_pron
  FROM gold.predicciones.pronosticos WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.pronosticos) AND serie = 'Citas' AND sede = :sede AND tipo IN ('Real', 'Pronóstico')
  GROUP BY 1
)
SELECT mes, 'Real' AS tipo, real AS valor FROM m CROSS JOIN baja
WHERE real > 0 AND ((dias_pron > 0 AND NOT es_baja) OR dias_real = day(last_day(mes)))
UNION ALL
SELECT mes, 'Esperado', esperado FROM m CROSS JOIN baja WHERE dias_pron > 0 AND NOT es_baja

-- @dataset ds_citas_rango: Citas · rango
-- Por mes desde el mes del corte: mínimo, esperado y máximo (el mes en curso incluye lo real).
-- Con confianza Baja no devuelve filas.
WITH baja AS (
  SELECT COUNT_IF(confiabilidad = 'Baja') > 0 AS es_baja FROM gold.predicciones.evaluacion
  WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
    AND serie = 'Citas' AND sede = :sede
),
m AS (
  SELECT date_trunc('MONTH', fecha) AS mes,
         SUM(IF(tipo = 'Real', valor, 0)) AS real, SUM(IF(tipo = 'Pronóstico', valor, 0)) AS esperado,
         SUM(IF(tipo = 'Pronóstico', minimo, 0)) AS minimo, SUM(IF(tipo = 'Pronóstico', maximo, 0)) AS maximo,
         COUNT_IF(tipo = 'Pronóstico') AS dias_pron
  FROM gold.predicciones.pronosticos WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.pronosticos) AND serie = 'Citas' AND sede = :sede AND tipo IN ('Real', 'Pronóstico')
  GROUP BY 1
)
-- Los espacios iniciales ordenan la leyenda: Mínimo, Esperado, Máximo.
SELECT mes, l.nivel, real + CASE l.nivel WHEN '  Mínimo' THEN minimo WHEN ' Esperado' THEN esperado
                                 ELSE maximo END AS valor
FROM m CROSS JOIN baja CROSS JOIN (VALUES ('  Mínimo'), (' Esperado'), ('Máximo')) AS l(nivel)
WHERE dias_pron > 0 AND NOT es_baja

-- @dataset ds_corte: Fecha de corte
SELECT MAX(fecha_corte) AS fecha_corte FROM gold.predicciones.pronosticos WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.pronosticos)

-- @dataset ds_importe_confianza: Importe vendido (S/) · confianza
-- Confianza del pronóstico: sale del error del modelo ganador en el torneo.
SELECT CASE confiabilidad WHEN 'Alta' THEN '🟢 Alta' WHEN 'Media' THEN '🟡 Media' ELSE '🔴 Baja: solo lo real' END
         AS confianza
FROM gold.predicciones.evaluacion
WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
  AND serie = 'Importe vendido (S/)' AND sede = 'Todas'

-- @dataset ds_importe_meses: Importe vendido (S/) · por mes
-- Meses completos: lo real. Desde el mes del corte: lo real del mes y lo esperado, apilados.
-- Con confianza Baja: solo los meses reales completos.
WITH baja AS (
  SELECT COUNT_IF(confiabilidad = 'Baja') > 0 AS es_baja FROM gold.predicciones.evaluacion
  WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
    AND serie = 'Importe vendido (S/)' AND sede = 'Todas'
),
m AS (
  SELECT date_trunc('MONTH', fecha) AS mes,
         SUM(IF(tipo = 'Real', valor, 0)) AS real, SUM(IF(tipo = 'Pronóstico', valor, 0)) AS esperado,
         COUNT_IF(tipo = 'Real') AS dias_real, COUNT_IF(tipo = 'Pronóstico') AS dias_pron
  FROM gold.predicciones.pronosticos WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.pronosticos) AND serie = 'Importe vendido (S/)' AND sede = 'Todas' AND tipo IN ('Real', 'Pronóstico')
  GROUP BY 1
)
SELECT mes, 'Real' AS tipo, real AS valor FROM m CROSS JOIN baja
WHERE real > 0 AND ((dias_pron > 0 AND NOT es_baja) OR dias_real = day(last_day(mes)))
UNION ALL
SELECT mes, 'Esperado', esperado FROM m CROSS JOIN baja WHERE dias_pron > 0 AND NOT es_baja

-- @dataset ds_importe_rango: Importe vendido (S/) · rango
-- Por mes desde el mes del corte: mínimo, esperado y máximo (el mes en curso incluye lo real).
-- Con confianza Baja no devuelve filas.
WITH baja AS (
  SELECT COUNT_IF(confiabilidad = 'Baja') > 0 AS es_baja FROM gold.predicciones.evaluacion
  WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
    AND serie = 'Importe vendido (S/)' AND sede = 'Todas'
),
m AS (
  SELECT date_trunc('MONTH', fecha) AS mes,
         SUM(IF(tipo = 'Real', valor, 0)) AS real, SUM(IF(tipo = 'Pronóstico', valor, 0)) AS esperado,
         SUM(IF(tipo = 'Pronóstico', minimo, 0)) AS minimo, SUM(IF(tipo = 'Pronóstico', maximo, 0)) AS maximo,
         COUNT_IF(tipo = 'Pronóstico') AS dias_pron
  FROM gold.predicciones.pronosticos WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.pronosticos) AND serie = 'Importe vendido (S/)' AND sede = 'Todas' AND tipo IN ('Real', 'Pronóstico')
  GROUP BY 1
)
-- Los espacios iniciales ordenan la leyenda: Mínimo, Esperado, Máximo.
SELECT mes, l.nivel, real + CASE l.nivel WHEN '  Mínimo' THEN minimo WHEN ' Esperado' THEN esperado
                                 ELSE maximo END AS valor
FROM m CROSS JOIN baja CROSS JOIN (VALUES ('  Mínimo'), (' Esperado'), ('Máximo')) AS l(nivel)
WHERE dias_pron > 0 AND NOT es_baja

-- @dataset ds_opt_sedes: Sedes
SELECT 'Todas' AS sede UNION ALL SELECT nombre FROM gold.configuracion.dim_sede

-- @dataset ds_recaudacion_confianza: Recaudación (S/) · confianza
-- Confianza del pronóstico: sale del error del modelo ganador en el torneo.
SELECT CASE confiabilidad WHEN 'Alta' THEN '🟢 Alta' WHEN 'Media' THEN '🟡 Media' ELSE '🔴 Baja: solo lo real' END
         AS confianza
FROM gold.predicciones.evaluacion
WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
  AND serie = 'Recaudación (S/)' AND sede = :sede

-- @dataset ds_recaudacion_meses: Recaudación (S/) · por mes
-- Meses completos: lo real. Desde el mes del corte: lo real del mes y lo esperado, apilados.
-- Con confianza Baja: solo los meses reales completos.
WITH baja AS (
  SELECT COUNT_IF(confiabilidad = 'Baja') > 0 AS es_baja FROM gold.predicciones.evaluacion
  WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
    AND serie = 'Recaudación (S/)' AND sede = :sede
),
m AS (
  SELECT date_trunc('MONTH', fecha) AS mes,
         SUM(IF(tipo = 'Real', valor, 0)) AS real, SUM(IF(tipo = 'Pronóstico', valor, 0)) AS esperado,
         COUNT_IF(tipo = 'Real') AS dias_real, COUNT_IF(tipo = 'Pronóstico') AS dias_pron
  FROM gold.predicciones.pronosticos WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.pronosticos) AND serie = 'Recaudación (S/)' AND sede = :sede AND tipo IN ('Real', 'Pronóstico')
  GROUP BY 1
)
SELECT mes, 'Real' AS tipo, real AS valor FROM m CROSS JOIN baja
WHERE real > 0 AND ((dias_pron > 0 AND NOT es_baja) OR dias_real = day(last_day(mes)))
UNION ALL
SELECT mes, 'Esperado', esperado FROM m CROSS JOIN baja WHERE dias_pron > 0 AND NOT es_baja

-- @dataset ds_recaudacion_rango: Recaudación (S/) · rango
-- Por mes desde el mes del corte: mínimo, esperado y máximo (el mes en curso incluye lo real).
-- Con confianza Baja no devuelve filas.
WITH baja AS (
  SELECT COUNT_IF(confiabilidad = 'Baja') > 0 AS es_baja FROM gold.predicciones.evaluacion
  WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
    AND serie = 'Recaudación (S/)' AND sede = :sede
),
m AS (
  SELECT date_trunc('MONTH', fecha) AS mes,
         SUM(IF(tipo = 'Real', valor, 0)) AS real, SUM(IF(tipo = 'Pronóstico', valor, 0)) AS esperado,
         SUM(IF(tipo = 'Pronóstico', minimo, 0)) AS minimo, SUM(IF(tipo = 'Pronóstico', maximo, 0)) AS maximo,
         COUNT_IF(tipo = 'Pronóstico') AS dias_pron
  FROM gold.predicciones.pronosticos WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.pronosticos) AND serie = 'Recaudación (S/)' AND sede = :sede AND tipo IN ('Real', 'Pronóstico')
  GROUP BY 1
)
-- Los espacios iniciales ordenan la leyenda: Mínimo, Esperado, Máximo.
SELECT mes, l.nivel, real + CASE l.nivel WHEN '  Mínimo' THEN minimo WHEN ' Esperado' THEN esperado
                                 ELSE maximo END AS valor
FROM m CROSS JOIN baja CROSS JOIN (VALUES ('  Mínimo'), (' Esperado'), ('Máximo')) AS l(nivel)
WHERE dias_pron > 0 AND NOT es_baja

-- @dataset ds_unidades_confianza: Unidades vendidas · confianza
-- Confianza del pronóstico: sale del error del modelo ganador en el torneo.
SELECT CASE confiabilidad WHEN 'Alta' THEN '🟢 Alta' WHEN 'Media' THEN '🟡 Media' ELSE '🔴 Baja: solo lo real' END
         AS confianza
FROM gold.predicciones.evaluacion
WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
  AND serie = 'Unidades vendidas' AND sede = 'Todas'

-- @dataset ds_unidades_meses: Unidades vendidas · por mes
-- Meses completos: lo real. Desde el mes del corte: lo real del mes y lo esperado, apilados.
-- Con confianza Baja: solo los meses reales completos.
WITH baja AS (
  SELECT COUNT_IF(confiabilidad = 'Baja') > 0 AS es_baja FROM gold.predicciones.evaluacion
  WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
    AND serie = 'Unidades vendidas' AND sede = 'Todas'
),
m AS (
  SELECT date_trunc('MONTH', fecha) AS mes,
         SUM(IF(tipo = 'Real', valor, 0)) AS real, SUM(IF(tipo = 'Pronóstico', valor, 0)) AS esperado,
         COUNT_IF(tipo = 'Real') AS dias_real, COUNT_IF(tipo = 'Pronóstico') AS dias_pron
  FROM gold.predicciones.pronosticos WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.pronosticos) AND serie = 'Unidades vendidas' AND sede = 'Todas' AND tipo IN ('Real', 'Pronóstico')
  GROUP BY 1
)
SELECT mes, 'Real' AS tipo, real AS valor FROM m CROSS JOIN baja
WHERE real > 0 AND ((dias_pron > 0 AND NOT es_baja) OR dias_real = day(last_day(mes)))
UNION ALL
SELECT mes, 'Esperado', esperado FROM m CROSS JOIN baja WHERE dias_pron > 0 AND NOT es_baja

-- @dataset ds_unidades_rango: Unidades vendidas · rango
-- Por mes desde el mes del corte: mínimo, esperado y máximo (el mes en curso incluye lo real).
-- Con confianza Baja no devuelve filas.
WITH baja AS (
  SELECT COUNT_IF(confiabilidad = 'Baja') > 0 AS es_baja FROM gold.predicciones.evaluacion
  WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.evaluacion) AND elegido
    AND serie = 'Unidades vendidas' AND sede = 'Todas'
),
m AS (
  SELECT date_trunc('MONTH', fecha) AS mes,
         SUM(IF(tipo = 'Real', valor, 0)) AS real, SUM(IF(tipo = 'Pronóstico', valor, 0)) AS esperado,
         SUM(IF(tipo = 'Pronóstico', minimo, 0)) AS minimo, SUM(IF(tipo = 'Pronóstico', maximo, 0)) AS maximo,
         COUNT_IF(tipo = 'Pronóstico') AS dias_pron
  FROM gold.predicciones.pronosticos WHERE generado_en = (SELECT MAX(generado_en) FROM gold.predicciones.pronosticos) AND serie = 'Unidades vendidas' AND sede = 'Todas' AND tipo IN ('Real', 'Pronóstico')
  GROUP BY 1
)
-- Los espacios iniciales ordenan la leyenda: Mínimo, Esperado, Máximo.
SELECT mes, l.nivel, real + CASE l.nivel WHEN '  Mínimo' THEN minimo WHEN ' Esperado' THEN esperado
                                 ELSE maximo END AS valor
FROM m CROSS JOIN baja CROSS JOIN (VALUES ('  Mínimo'), (' Esperado'), ('Máximo')) AS l(nivel)
WHERE dias_pron > 0 AND NOT es_baja
