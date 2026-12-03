-- Propiedad delta.appendOnly de una tabla de Bronze: los lotes solo se anexan. Lo usa notebooks/lote.py.
SHOW TBLPROPERTIES IDENTIFIER(:tabla) ('delta.appendOnly')
