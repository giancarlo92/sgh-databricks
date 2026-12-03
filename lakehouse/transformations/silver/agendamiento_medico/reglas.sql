-- Reglas de calidad de Silver de agendamiento_medico. generate.py las lee junto a contract.json.
-- Cada regla empieza con una línea «-- @regla <tabla> <reject|warn> <etiqueta>» y debajo va su
-- condición SQL tal cual, escrita como debe cumplirse la fila válida. reject: si la condición no se
-- cumple, la fila va a cuarentena con la etiqueta como motivo. warn: la fila se publica con la
-- etiqueta en advertencias. En cada tabla se respeta el orden de este archivo.

-- @regla appointments warn horario_invertido
start_time IS NULL OR end_time IS NULL OR end_time > start_time

-- @regla physician_schedule_blocks warn horario_invertido
start_time IS NULL OR end_time IS NULL OR end_time > start_time
