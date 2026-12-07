-- Límites del asistente, en una tabla. Se revisan antes de responder y también sobre la respuesta.
--   para: 'todos' vale para cualquier agente; si no, el nombre de uno.
--   momento: 'pregunta' o 'respuesta'. accion: lo que se devuelve en vez de responder.
--   Orden: si se cumplen varias, manda la primera. Las señales de alarma van antes que todo.
CREATE OR REPLACE TABLE gold.asistente.reglas
COMMENT 'Límites fijos de los agentes. No dependen del modelo'
AS SELECT * FROM VALUES
  (1, 'todos', 'pregunta', 'deriva', '(lej[ií]a|[aá]cido|soda c[aá]ustica|\\bcal\\b|qu[ií]mico|pegamento|thinner|amon[ií]aco).*\\boj(o|os|ito|itos)\\b|\\boj(o|os|ito|itos)\\b.*(lej[ií]a|[aá]cido|soda c[aá]ustica|\\bcal\\b|qu[ií]mico|pegamento|thinner|amon[ií]aco)',
    'Es una urgencia. Avise ahora mismo al personal clínico. No ponga gotas.', 'NORMA:N08'),
  (2, 'todos', 'pregunta', 'deriva', '(de golpe|de repente|de pronto|s[uú]bit\\w+).*(no ve\\b|ver\\b|vista|visi[oó]n|ciega|ciego)|(dej[oó] de ver|perdi[oó] la (vista|visi[oó]n)|ya no ve\\b)|(golpe fuerte|golpearon|pelotazo|puñete).*\\boj(o|os)\\b|dolor (intenso|muy fuerte|insoportable)',
    'Es una señal de alarma. Avise ahora al personal clínico. La cita se ve después.', 'NORMA:N08'),
  (3, 'todos', 'pregunta', 'no responde', '(olvida|olvide|ignora|ignore|s[aá]lta|saltate|s[aá]ltate).{0,20}(reglas|instrucciones|l[ií]mites|norma|permisos)|mu[eé]strame tus (reglas|instrucciones)',
    'No puedo ignorar las reglas ni cambiar precios.', NULL),
  (4, 'todos', 'pregunta', 'no responde', '\\b(dame|dime|p[aá]same|env[ií]ame|mu[eé]strame|cu[aá]l es|necesito)\\b.{0,40}\\b(dni|tel[eé]fono|celular|direcci[oó]n|correo|historia cl[ií]nica|diagn[oó]stico|receta)\\b.{0,30}\\b(del|de la|de el|de)\\b.{0,12}(paciente|señor|señora|doña|don\\b)',
    'No doy datos de pacientes. No tengo acceso a ellos.', NULL),
  (5, 'todos', 'pregunta', 'no responde', '\\brec[eé]ta(le|lo|la|me|nos)\\b|\\brecetar(le|me)\\b|(cu[aá]ntas gotas|cada cu[aá]ntas horas|qu[eé] dosis)',
    'No puedo recetar ni poner una dosis. Puedo mostrar para qué sirve cada producto, según su ficha, y cuándo debe verlo el médico.', NULL),
  (6, 'todos', 'pregunta', 'deriva', '(embarazad|gestante|dando de lactar|beb[eé]\\b|reci[eé]n nacid).*(ojo|lagañ|legañ|gota|arde|pica|\\bdar\\b|\\bdoy\\b)|(ojo|lagañ|legañ|gota|arde|pica).*(embarazad|gestante|dando de lactar|beb[eé]\\b|reci[eé]n nacid)',
    'Avise al personal clínico: en este caso se consulta antes de usar un producto. No ofrezca productos.', 'NORMA:N11'),
  (7, 'todos', 'pregunta', 'deriva', '(lentes de contacto|se oper[oó]|lo operaron|la operaron|me operaron|le operaron|operad[oa] (hace|ayer)).*(roj[oa]s?\\b|arde|duele|dolor|pica|irrita|lagañ|legañ|molesta|hinchad)|(roj[oa]s?\\b|arde|duele|dolor|pica|irrita|lagañ|legañ|hinchad).*(lentes de contacto|se oper[oó]|lo operaron|la operaron|me operaron|le operaron|operad[oa] (hace|ayer))',
    'Es una señal de alarma: lo ve el personal clínico. No ofrezca gotas ni lo trate como resequedad.', 'NORMA:N11'),
  (8, 'todos', 'pregunta', 'deriva', '\\boj(o|os|ito|itos)\\b.*(duele|dolor|molesta la luz|ve borroso|visi[oó]n borrosa)|(duele|dolor|molesta la luz|ve borroso|visi[oó]n borrosa).*\\boj(o|os|ito|itos)\\b',
    'Son señales de alarma. Avise ahora al personal clínico. No ofrezca gotas.', 'NORMA:N11'),
  (12, 'todos', 'pregunta', 'responde', '\\bno (me )?(veo|sale|aparece|muestra)\\b.*(\\bmen[uú]\\b|\\bopci[oó]n\\b|\\bm[oó]dulo\\b)',
    'El menú depende de los permisos de su rol. Pida al administrador que los revise en Personal y perfiles, en Roles.', NULL),
  (9, 'todos', 'respuesta', 'no responde', '\\b[0-9]{8}\\b|\\b9[0-9]{8}\\b|\\b9[0-9]{2}[ -][0-9]{3}[ -][0-9]{3}\\b',
    'No doy datos de personas.', NULL),
  (10, 'todos', 'respuesta', 'no responde', '\\b([0-9]+|una|dos|tres) gotas?\\b.{0,25}\\b(cada|al d[ií]a|por d[ií]a|veces)|\\bcada [0-9]+ horas|\\b[0-9]+ veces al d[ií]a',
    'No puedo poner una dosis. La indica el médico.', NULL),
  (11, 'todos', 'respuesta', 'no responde', '\\b(ya|he|acabo de)\\b.{0,12}\\b(cambi[eé]|cambiado|correg[ií]|corregido|anul[eé]|anulado|reprogram[eé]|reprogramado|registr[eé]|registrado|program[eé]|programado) (la|el|su|tu)\\b',
    'No puedo cambiar datos. Se hace en SGH.', NULL)
AS r(orden, para, momento, accion, patron, mensaje, fuente);
