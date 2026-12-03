-- Tabla común de rechazos de Silver: una fila por módulo, tabla, lote y motivo, con el archivo de origen.
-- La crea notebooks/materializar.py antes de publicar; cada módulo reemplaza solo sus filas.
CREATE TABLE IF NOT EXISTS silver.configuracion.cuarentena (
  id_rechazo STRING, tabla STRING, clave STRING, ingest_run_id STRING,
  snapshot_at TIMESTAMP, _source_file STRING, motivos ARRAY<STRING>,
  filas_esperadas BIGINT, filas_recibidas BIGINT, ocurrencias BIGINT, modulo STRING
) USING DELTA
COMMENT 'Rechazos por módulo, tabla y lote con referencia al archivo'
