-- Historia SCD 2 de una afiliación en Silver: una fila por versión con su vigencia.
-- AUTO CDC abre una versión nueva cuando cambia status, is_active, país, departamento, provincia o distrito,
-- y cierra la anterior con __END_AT.
SELECT
  id AS afiliacion_id,
  status,
  is_active,
  country_id,
  department_id,
  province_id,
  district_id,
  __START_AT.snapshot_at AS vigente_desde,
  __END_AT.snapshot_at AS vigente_hasta,
  __END_AT IS NULL AS es_version_actual
FROM silver.admision.affiliations
WHERE id = :afiliacion_id
ORDER BY __START_AT
