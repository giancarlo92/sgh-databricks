-- Reglas de calidad de Silver de centro_quirurgico. generate.py las lee junto a contract.json.
-- Cada regla empieza con una línea «-- @regla <tabla> <reject|warn> <etiqueta>» y debajo va su
-- condición SQL tal cual, escrita como debe cumplirse la fila válida. reject: si la condición no se
-- cumple, la fila va a cuarentena con la etiqueta como motivo. warn: la fila se publica con la
-- etiqueta en advertencias. En cada tabla se respeta el orden de este archivo.

-- @regla surgery_schedule reject estado_cirugia_valido
surgery_status_id IS NULL OR surgery_status_id IN (1, 2, 3)

-- @regla surgery_schedule_eye reject ojo_valido
eye IS NULL OR eye IN ('OD', 'OI')

-- @regla surgery_record reject orden_horas_cirugia
start_time IS NULL OR end_time IS NULL OR end_time > start_time

-- @regla surgery_record_eye reject ojo_valido
eye IS NULL OR eye IN ('OD', 'OI')
