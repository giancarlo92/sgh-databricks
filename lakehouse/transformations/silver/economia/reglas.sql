-- Reglas de calidad de Silver de economia. generate.py las lee junto a contract.json.
-- Cada regla empieza con una línea «-- @regla <tabla> <reject|warn> <etiqueta>» y debajo va su
-- condición SQL tal cual, escrita como debe cumplirse la fila válida. reject: si la condición no se
-- cumple, la fila va a cuarentena con la etiqueta como motivo. warn: la fila se publica con la
-- etiqueta en advertencias. En cada tabla se respeta el orden de este archivo.

-- @regla payment_plan_installments warn importe_cuota_negativo
installment_amount IS NULL OR installment_amount >= 0
