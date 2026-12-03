-- Motivo de consulta de la anamnesis clasificado, extraído y anonimizado con AI Functions (job SGH - Motivos de consulta).
--   * Solo los textos que aún no tienen clasificación llaman a la IA: como máximo :max_textos por corrida,
--     empezando por los más repetidos. Las anamnesis con un texto ya clasificado reutilizan ese resultado.
--   * La tabla nace con sus máscaras. gold.seguridad.mascara_motivo la crea antes el job SGH - Seguridad.
--   * El job corre como administrador: el MERGE lee el texto completo de la tabla para reutilizarlo.

CREATE TABLE IF NOT EXISTS gold.atenciones.motivos_consulta (
  anamnesis_id       INT NOT NULL COMMENT 'Anamnesis de SGH (silver.atenciones.encounter_anamnesis.id)',
  encuentro_id       INT COMMENT 'Encuentro clínico. Une con atenciones.flujo_atenciones.encuentro_id para la fecha, la sede y la especialidad',
  motivo             STRING COMMENT 'Motivo de consulta tal como se escribió. Solo administrador y clínico; los demás leen motivo_anonimizado'
                     MASK gold.seguridad.mascara_reservado,
  motivo_anonimizado STRING COMMENT 'El motivo con nombres, teléfonos, correos, DNI y direcciones cambiados por [MASKED] (ai_mask)'
                     MASK gold.seguridad.mascara_motivo,
  categoria          STRING COMMENT 'Motivo principal (ai_classify): Visión borrosa, Ojo rojo o irritado, Cuerpo extraño o golpe, Dolor o cansancio visual, Enfermedad conocida, Control o chequeo, Lentes o medida u Otro'
                     MASK gold.seguridad.mascara_motivo,
  ojo                STRING COMMENT 'Ojo afectado según el texto: derecho, izquierdo o ambos. Vacío si el texto no lo dice (ai_extract)'
                     MASK gold.seguridad.mascara_motivo,
  desde              STRING COMMENT 'Hace cuánto empezó la molestia, como se escribió, por ejemplo hace 3 días (ai_extract)'
                     MASK gold.seguridad.mascara_motivo,
  clasificado_en     TIMESTAMP COMMENT 'Cuándo se llamó a la IA para este texto'
)
COMMENT 'Una fila por anamnesis con motivo de consulta, clasificado con AI Functions. Caja, farmacia y quien no tiene rol no ven el texto ni la clasificación';

MERGE INTO gold.atenciones.motivos_consulta AS t
USING (
  WITH anamnesis AS (
    SELECT id AS anamnesis_id, encounter_id AS encuentro_id, trim(reason) AS motivo
    FROM silver.atenciones.encounter_anamnesis
    WHERE nullif(trim(reason), '') IS NOT NULL
  ),
  guardados AS (
    SELECT motivo, motivo_anonimizado, categoria, ojo, desde, clasificado_en
    FROM gold.atenciones.motivos_consulta
    WHERE categoria IS NOT NULL
    QUALIFY row_number() OVER (PARTITION BY motivo ORDER BY clasificado_en DESC) = 1
  ),
  pendientes AS (
    SELECT a.motivo
    FROM anamnesis AS a
    LEFT ANTI JOIN guardados AS g ON a.motivo = g.motivo
    GROUP BY a.motivo
    ORDER BY count(*) DESC, a.motivo
    LIMIT cast(:max_textos AS INT)
  ),
  ia AS (
    SELECT motivo,
      ai_classify(motivo, '{
        "Visión borrosa": "ve borroso, nublado o poco, de lejos o de cerca",
        "Ojo rojo o irritado": "ojo rojo, ardor, picazón o prurito, lagrimeo, legañas, inflamación o conjuntivitis",
        "Cuerpo extraño o golpe": "algo le cayó al ojo, sensación de arenilla o cuerpo extraño, esquirla, o recibió un golpe",
        "Dolor o cansancio visual": "dolor del ojo, dolor de cabeza o cefalea, o cansancio al ver",
        "Enfermedad conocida": "viene por una enfermedad ya diagnosticada: catarata, pterigión o carnosidad, glaucoma, chalazión",
        "Control o chequeo": "control anual, chequeo preventivo, revisión o control después de una cirugía",
        "Lentes o medida": "cambio de lentes, actualizar la medida, refracción o dejar de usar lentes",
        "Otro": "otro motivo o un texto sin motivo claro"}') AS clase,
      -- En mayúsculas, ai_mask confunde síntomas con nombres; en minúsculas no. "px" (paciente) también lo confundía.
      upper(ai_mask(regexp_replace(lower(motivo), '\\bpx\\b', 'paciente'),
        array('nombre de persona', 'número de teléfono', 'correo electrónico', 'número de DNI', 'dirección'))) AS motivo_anonimizado,
      ai_extract(motivo, '{
        "ojo": {"type": "enum", "labels": ["derecho", "izquierdo", "ambos"],
                "description": "ojo afectado: OD es el derecho, OI el izquierdo y AO ambos"},
        "desde": {"type": "string", "description": "hace cuánto empezó la molestia, por ejemplo hace 3 días"}}') AS extraido
    FROM pendientes
  ),
  nuevos AS (
    SELECT motivo, motivo_anonimizado,
      clase:response[0]::string AS categoria,
      extraido:response.ojo.value::string AS ojo,
      extraido:response.desde.value::string AS desde,
      current_timestamp() AS clasificado_en
    FROM ia
  ),
  resultados AS (
    SELECT * FROM guardados
    UNION ALL
    SELECT * FROM nuevos
  )
  SELECT a.anamnesis_id, a.encuentro_id, a.motivo,
    r.motivo_anonimizado, r.categoria, r.ojo, r.desde, r.clasificado_en
  FROM anamnesis AS a
  JOIN resultados AS r ON a.motivo = r.motivo
) AS s
ON t.anamnesis_id = s.anamnesis_id
WHEN MATCHED AND NOT (t.encuentro_id <=> s.encuentro_id AND t.motivo <=> s.motivo AND t.clasificado_en <=> s.clasificado_en)
  THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *
WHEN NOT MATCHED BY SOURCE THEN DELETE;
