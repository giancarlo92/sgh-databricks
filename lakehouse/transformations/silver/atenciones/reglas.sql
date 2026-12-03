-- Reglas de calidad de Silver de atenciones. generate.py las lee junto a contract.json.
-- Cada regla empieza con una línea «-- @regla <tabla> <reject|warn> <etiqueta>» y debajo va su
-- condición SQL tal cual, escrita como debe cumplirse la fila válida. reject: si la condición no se
-- cumple, la fila va a cuarentena con la etiqueta como motivo. warn: la fila se publica con la
-- etiqueta en advertencias. En cada tabla se respeta el orden de este archivo.

-- @regla clinical_encounter warn atencion_sin_marca_triaje
attended_at IS NULL OR triage_at IS NOT NULL

-- @regla clinical_encounter warn triaje_posterior_atencion
attended_at IS NULL OR triage_at IS NULL OR triage_at <= attended_at

-- @regla clinical_encounter warn refraccion_posterior_atencion
attended_at IS NULL OR refraction_at IS NULL OR refraction_at <= attended_at

-- @regla encounter_exam reject ojo_valido
eye IS NULL OR eye IN ('OD', 'OI')

-- @regla encounter_diagnosis reject ojo_valido
eye IS NULL OR eye IN ('OD', 'OI', 'NA')

-- @regla encounter_procedure reject ojo_valido
eye IS NULL OR eye IN ('OD', 'OI', 'NA')

-- @regla encounter_refraction_detail reject ojo_valido
eye IS NULL OR eye IN ('OD', 'OI')

-- @regla encounter_files reject tamano_archivo_positivo
file_size > 0

-- @regla prescription_detail reject cantidad_receta_positiva
quantity > 0

-- @regla prescription_detail reject cantidad_dispensada_no_negativa
dispensed_quantity IS NULL OR dispensed_quantity >= 0

-- @regla prescription_detail warn cantidad_dispensada_supera_receta
quantity IS NULL OR dispensed_quantity IS NULL OR dispensed_quantity <= quantity
