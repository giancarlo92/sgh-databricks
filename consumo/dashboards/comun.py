"""Valores y formatos que comparten los dashboards de SGH.

Las consultas de cada dashboard están en consumo/sql/<tablero>.sql.
"""

# Rango inicial del filtro Fechas y valores de "sin filtro" de las listas.
DESDE_INICIAL = "2026-01-01"
HASTA_INICIAL = "2027-12-31"
TODAS = "Todas"
TODOS = "Todos"

# Formatos de número y fecha de los widgets.
MONEDA = {"type": "number-plain", "abbreviation": "compact", "decimalPlaces": {"type": "max", "places": 1}}
PORCENTAJE = {"type": "number-percent", "decimalPlaces": {"type": "max", "places": 1}}
ENTERO = {"type": "number-plain", "abbreviation": "none", "decimalPlaces": {"type": "max", "places": 0}}
FECHA = {"type": "date", "dateTimeFormat": "DD/MM/YYYY"}
