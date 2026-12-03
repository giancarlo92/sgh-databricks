-- Tablas que ya existen en el esquema del módulo, con su tipo y formato. Lo usa notebooks/lote.py.
SELECT table_name, table_type, data_source_format
FROM IDENTIFIER(:catalogo || '.information_schema.tables')
WHERE table_schema = :esquema
