-- Reglas de calidad de Silver de farmacia. generate.py las lee junto a contract.json.
-- Cada regla empieza con una línea «-- @regla <tabla> <reject|warn> <etiqueta>» y debajo va su
-- condición SQL tal cual, escrita como debe cumplirse la fila válida. reject: si la condición no se
-- cumple, la fila va a cuarentena con la etiqueta como motivo. warn: la fila se publica con la
-- etiqueta en advertencias. En cada tabla se respeta el orden de este archivo.

-- @regla pharmacy_warehouse_stock warn stock_negativo
quantity IS NULL OR quantity >= 0

-- @regla pharmacy_warehouse_stock_detail warn stock_negativo
quantity IS NULL OR quantity >= 0

-- @regla pharmacy_dispensation_pre_sale_detail warn cantidad_preventa_no_positiva
quantity IS NULL OR quantity > 0

-- @regla pharmacy_dispensation_pre_sale_detail warn importe_linea_preventa
quantity IS NULL OR price IS NULL OR total IS NULL OR ABS(total - ROUND(try_multiply(quantity, price), 6)) <= 0.000001

-- @regla pharmacy_dispensation_sale_detail warn cantidad_venta_no_positiva
quantity IS NULL OR quantity > 0

-- @regla pharmacy_dispensation_sale_detail warn importe_linea_venta
quantity IS NULL OR price IS NULL OR total IS NULL OR ABS(total - ROUND(try_multiply(quantity, price), 6)) <= 0.000001
