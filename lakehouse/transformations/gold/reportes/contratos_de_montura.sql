-- :sede_id, :desde y :hasta aceptan NULL. El rango de fecha de emisión es inclusivo.
WITH filtro AS (
  SELECT CAST(:sede_id AS INT) AS sede_id, CAST(:desde AS DATE) AS desde, CAST(:hasta AS DATE) AS hasta
), detalle AS (
  SELECT
    contrato.*,
    SUM(contrato.importe_generado) OVER () AS total_generado,
    SUM(contrato.importe_pagado) OVER () AS suma_pagada,
    COUNT_IF(contrato.es_activo AND contrato.varias_preventas_cobradas) OVER () AS contratos_por_conciliar
  FROM gold.farmacia.contratos_montura AS contrato
  CROSS JOIN filtro
  WHERE (filtro.sede_id IS NULL OR contrato.sede_id = filtro.sede_id)
    AND (filtro.desde IS NULL OR contrato.fecha_emision >= filtro.desde)
    AND (filtro.hasta IS NULL OR contrato.fecha_emision <= filtro.hasta)
)
SELECT
  contrato_id,
  sede_id,
  numero_contrato,
  fecha_emision,
  afiliacion_id,
  es_activo,
  estado,
  importe_total,
  importe_adelanto,
  importe_descuento,
  saldo_registrado,
  saldo_contractual,
  importe_generado,
  importe_pagado,
  cantidad_preventas_cobradas,
  preventa_cobrada_id,
  importe_primera_preventa_cobrada,
  varias_preventas_cobradas,
  contratos_por_conciliar,
  total_generado,
  CASE WHEN contratos_por_conciliar = 0 THEN suma_pagada END AS total_pagado,
  CASE WHEN contratos_por_conciliar = 0 THEN total_generado - suma_pagada END AS saldo_resumen
FROM detalle
ORDER BY fecha_emision, numero_contrato, contrato_id;
