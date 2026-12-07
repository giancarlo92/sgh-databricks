-- Todo lo que el asistente puede usar para responder, en una sola consulta. Una fila por texto o dato.
--   :pregunta   la pregunta completa.
--   :busquedas  lista JSON con la misma pregunta dicha de otras formas.
--   :temas      lista JSON: web, producto, servicio, norma, molestia, precio, stock, lotes, vencimientos, minimos, movimientos, agenda.
--   :almacen    parte del nombre de un almacén o de su ciudad. Vacío: todos.
--   :desde      primera fecha de los movimientos. Vacío: no se muestran.
--   :dias       días hasta el vencimiento.
--   :rasgos     lista JSON de lo que debe cumplir una luna o montura. Vacía: no se elige por rasgos.
--   :medida     medida de la luna. Vacía: no se sabe.
--   :fecha, :hasta  días de la agenda (AAAA-MM-DD). Vacío: hoy; como mucho 7 días.
--   :especialidad, :sede, :medico  palabras para filtrar la agenda. Vacío: todo.
--   :horario    mañana o tarde. Vacío: todo el día.
WITH pedido AS (
  SELECT from_json(:temas, 'ARRAY<STRING>') AS temas, coalesce(upper(trim(:almacen)), '') AS almacen, try_to_date(:desde) AS desde,
    coalesce(try_cast(:dias AS INT), 30) AS dias, from_json(:rasgos, 'ARRAY<STRING>') AS rasgos, abs(try_cast(:medida AS DOUBLE)) AS medida,
    concat(' ', regexp_replace(translate(lower(:pregunta), 'áéíóúü', 'aeiouu'), '[^a-z0-9ñ-]+', ' '), ' ') AS palabras,
    coalesce(try_to_date(:fecha), current_date()) AS dia,
    split(regexp_replace(translate(lower(:especialidad), 'áéíóúü', 'aeiouu'), '[^a-z0-9ñ]+', ' '), ' ') AS especialidad,
    split(regexp_replace(translate(lower(:medico), 'áéíóúü', 'aeiouu'), '[^a-z0-9ñ]+', ' '), ' ') AS medico,
    upper(trim(:sede)) AS sede, lower(trim(:horario)) AS horario
),
dias AS (
  SELECT dia, least(greatest(coalesce(try_to_date(:hasta), dia), dia), date_add(dia, 6)) AS hasta FROM pedido
),
-- La agenda de los días pedidos. Una palabra vale si el nombre la contiene (sus primeras 6 letras: pediatría encuentra PEDIATRICA).
en_agenda AS (
  SELECT a.*, IF(hora < '13:00', 'mañana', 'tarde') AS parte FROM gold.asistente.agenda AS a CROSS JOIN pedido CROSS JOIN dias
  WHERE array_contains(temas, 'agenda') AND a.fecha BETWEEN dias.dia AND dias.hasta AND contains(coalesce(a.sede, ''), pedido.sede)
    AND forall(pedido.especialidad, x -> length(x) < 3 OR contains(translate(lower(a.especialidad), 'áéíóúü', 'aeiouu'), left(x, 6)))
    AND forall(pedido.medico, x -> length(x) < 3 OR contains(translate(lower(coalesce(a.medico, '')), 'áéíóúü', 'aeiouu'), x))
    AND (pedido.horario NOT IN ('mañana', 'tarde') OR IF(a.hora < '13:00', 'mañana', 'tarde') = pedido.horario)
),
en_citas AS (
  SELECT c.* FROM gold.asistente.citas AS c CROSS JOIN pedido CROSS JOIN dias
  WHERE array_contains(temas, 'agenda') AND c.fecha BETWEEN dias.dia AND dias.hasta AND contains(coalesce(c.sede, ''), pedido.sede)
    AND forall(pedido.especialidad, x -> length(x) < 3 OR contains(translate(lower(c.especialidad), 'áéíóúü', 'aeiouu'), left(x, 6)))
    AND forall(pedido.medico, x -> length(x) < 3 OR contains(translate(lower(coalesce(c.medico, '')), 'áéíóúü', 'aeiouu'), x))
),
dia_semana AS (
  SELECT d, element_at(array('domingo', 'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado'), dayofweek(d)) AS nombre
  FROM dias, LATERAL explode(sequence(dias.dia, dias.hasta)) AS s(d)
),
busquedas AS (
  SELECT DISTINCT q FROM (SELECT explode(array_append(from_json(:busquedas, 'ARRAY<STRING>'), :pregunta)) AS q) WHERE trim(q) <> ''
),

-- 1. Buscar por significado en los tres buscadores. Vale el mejor puesto entre todas las formas de preguntar.
crudo AS (
  SELECT q, 'manual' AS tipo, b.id, b.search_score AS puntaje
  FROM busquedas, LATERAL (SELECT * FROM vector_search(index => 'gold.asistente.manual_indice', query_text => q, num_results => 8)) AS b
  UNION ALL
  SELECT q, b.tipo, b.id, b.search_score
  FROM busquedas, LATERAL (SELECT * FROM vector_search(index => 'gold.asistente.textos_indice', query_text => q, num_results => 100)) AS b
  UNION ALL
  SELECT q, 'producto', b.id, b.search_score
  FROM busquedas, LATERAL (SELECT * FROM vector_search(index => 'gold.asistente.productos_indice', query_text => q, num_results => 30)) AS b
),
puestos AS (
  SELECT tipo, id, min(puesto) AS mejor, max(puntaje) AS puntaje
  FROM (SELECT *, row_number() OVER (PARTITION BY q, tipo ORDER BY puntaje DESC) AS puesto FROM crudo)
  GROUP BY tipo, id
),
ordenados AS (
  SELECT tipo, id, row_number() OVER (PARTITION BY tipo ORDER BY mejor, puntaje DESC) AS puesto FROM puestos
),

-- 2. Buscar por nombre o código exacto: un nombre como GAAP no tiene significado que comparar.
nombrados AS (
  SELECT DISTINCT n.id FROM gold.asistente.nombres AS n CROSS JOIN pedido
  WHERE contains(palabras, concat(' ', n.codigo, ' ')) OR contains(palabras, concat(' ', n.nombre, ' '))
),
-- Los servicios que cumplen todo lo que se nombró: «faco con vitrectomía» pide los dos.
pedidos AS (
  SELECT DISTINCT s.patron FROM gold.asistente.servicios AS s CROSS JOIN pedido WHERE palabras RLIKE s.pregunta
),
coinciden AS (
  SELECT codigo, nombre FROM gold.asistente.servicios JOIN pedidos USING (patron)
  GROUP BY codigo, nombre, combinado
  HAVING count(*) = (SELECT count(*) FROM pedidos) AND (NOT combinado OR count(*) > 1)
),
-- 3. La ficha de un producto y los productos de una ficha van juntos.
en_ficha AS (
  SELECT DISTINCT ficha, id AS producto FROM gold.asistente.nombres WHERE ficha IS NOT NULL
),
fichas AS (
  SELECT id, puesto FROM ordenados WHERE tipo = 'ficha' AND puesto <= 8
  UNION ALL SELECT ficha, 0 FROM en_ficha JOIN nombrados ON id = producto
  -- Para una molestia van todas las fichas que alivian, no solo las más parecidas.
  UNION ALL SELECT id, 1 FROM gold.asistente.textos CROSS JOIN pedido
    WHERE tipo = 'ficha' AND texto_buscar RLIKE 'lubricante|alergia|alérgica' AND array_contains(temas, 'molestia')
),
productos AS (
  SELECT id, 0 AS puesto FROM nombrados
  UNION ALL SELECT e.producto, 1 FROM en_ficha AS e JOIN fichas AS f ON f.id = e.ficha
  UNION ALL SELECT id, puesto FROM ordenados WHERE tipo = 'producto' AND (puesto <= 30 OR (puesto <= 60 AND id LIKE 'LUNAS:%'))
),
-- 4. Una tarea larga de la web sigue en la toma vecina.
tomas AS (
  SELECT CAST(substr(id, 6) AS INT) AS n, puesto FROM ordenados WHERE tipo = 'manual' AND puesto <= 8
),
manual AS (
  SELECT n, puesto FROM tomas
  UNION ALL SELECT n + d, puesto + 0.5 FROM tomas, LATERAL explode(array(-1, 1)) AS v(d) WHERE puesto <= 4
),
textos AS (
  SELECT 'manual' AS tipo, m.id, min(x.puesto) AS puesto, m.texto_responder AS texto
  FROM manual AS x JOIN gold.asistente.manual AS m ON m.id = concat('TOMA:', lpad(x.n, 3, '0')) CROSS JOIN pedido
  -- El manual se deja fuera solo si la pregunta no puede ser de la web.
  WHERE array_contains(temas, 'web') OR NOT (size(rasgos) > 0 OR arrays_overlap(temas, array('molestia', 'precio', 'stock', 'lotes', 'vencimientos', 'minimos', 'movimientos')))
  GROUP BY ALL
  UNION ALL
  SELECT 'ficha', t.id, min(f.puesto), t.texto_responder
  FROM fichas AS f JOIN gold.asistente.textos AS t ON t.id = f.id CROSS JOIN pedido
  WHERE (arrays_overlap(temas, array('producto', 'molestia')) AND (size(rasgos) = 0 OR f.id LIKE 'FICHA:lunas%')) OR f.puesto = 0 GROUP BY ALL
  UNION ALL
  SELECT t.tipo, t.id, o.puesto, t.texto_responder
  FROM ordenados AS o JOIN gold.asistente.textos AS t ON t.id = o.id
  CROSS JOIN pedido
  WHERE o.tipo IN ('norma', 'servicio') AND (o.puesto <= 3 OR (o.tipo = 'norma' AND array_contains(temas, 'norma')) OR (o.tipo = 'servicio' AND o.puesto <= 10 AND arrays_overlap(temas, array('servicio', 'precio'))))
  UNION ALL
  SELECT t.tipo, t.id, o.puesto, t.texto_responder
  FROM ordenados AS o JOIN gold.asistente.textos AS t ON t.id = o.id CROSS JOIN pedido
  WHERE o.tipo = 'limite' AND o.puesto <= 3 AND NOT arrays_overlap(temas, array('molestia', 'stock', 'lotes'))
  UNION ALL
  SELECT 'producto', p.id, min(x.puesto), p.texto_responder
  FROM productos AS x JOIN gold.asistente.productos AS p ON p.id = x.id CROSS JOIN pedido
  WHERE x.puesto = 0 OR (arrays_overlap(temas, array('producto', 'molestia')) AND (size(rasgos) = 0 OR (x.id LIKE 'LUNAS:%' AND x.puesto <= 10))) GROUP BY ALL
),

-- 5. Datos exactos. Si la pregunta nombra un producto, solo de ese y de los que comparten su ficha.
medidos AS (
  SELECT DISTINCT explode(p.productos) AS producto_id
  FROM gold.asistente.productos AS p
  JOIN (SELECT id FROM nombrados
        UNION SELECT e2.producto FROM nombrados JOIN en_ficha AS e1 ON e1.producto = id JOIN en_ficha AS e2 ON e2.ficha = e1.ficha
        UNION SELECT id FROM productos CROSS JOIN pedido WHERE puesto <= 6 AND NOT EXISTS (SELECT 1 FROM nombrados) AND arrays_overlap(temas, array('producto', 'molestia', 'stock', 'lotes'))) AS x ON x.id = p.id
),
datos AS (
  -- Misma sustancia (misma ficha) y misma concentración que un producto nombrado.
  SELECT 'iguales' AS tipo, concat('IGUALES:', upper(n.codigo)) AS id, 0 AS puesto,
    concat('IGUALES a ', n.marca, ' (', upper(n.codigo), '), de ', CAST(n.concentracion AS DOUBLE), ' %: ',
      coalesce(string_agg(concat(o.marca, ' (', upper(o.codigo), ')'), ', '), 'ninguno'), '. Misma sustancia y misma concentración.') AS texto
  FROM gold.asistente.nombres AS n
  LEFT JOIN gold.asistente.nombres AS o ON o.ficha = n.ficha AND o.concentracion = n.concentracion AND o.codigo <> n.codigo
  WHERE n.id IN (SELECT id FROM nombrados) AND n.concentracion IS NOT NULL
  GROUP BY n.codigo, n.marca, n.concentracion
  UNION ALL
  -- Lunas y monturas que cumplen todos los rasgos pedidos y, si se sabe, la medida.
  SELECT 'opciones', IF(es_luna, 'LUNAS QUE CUMPLEN', 'MONTURAS QUE CUMPLEN'), 0,
    concat(IF(es_luna, 'Lunas que cumplen', 'Monturas que cumplen'), ' (', array_join(max(rasgos_pedidos), ', '), coalesce(concat(', medida ', CAST(max(medida) AS DECIMAL(5, 2))), ''), '): ',
      array_join(transform(slice(array_sort(collect_list(struct(nombre, codigo))), 1, 40), x -> concat(x.nombre, ' (', x.codigo, ')')), '; '), '.')
  FROM (
    SELECT o.*, p.rasgos AS rasgos_pedidos, p.medida FROM gold.asistente.optica AS o CROSS JOIN pedido AS p
    WHERE size(p.rasgos) > 0 AND forall(p.rasgos, x -> contains(o.rasgos, lower(x)))
      AND (p.medida IS NULL OR NOT es_luna OR medida_desde IS NULL OR (p.medida >= medida_desde AND p.medida <= medida_hasta))
  )
  GROUP BY es_luna HAVING count(*) <= 100
  UNION ALL
  -- Lo que alivia una molestia leve según las fichas. Nunca antibióticos, corticoides ni gotas para la presión.
  SELECT 'alivian', concat('ALIVIAN:', molestia), 0,
    concat(string_agg(concat(upper(n.marca), ' (', upper(n.codigo), ')'), ', ') WITHIN GROUP (ORDER BY n.marca), '.')
  FROM (
    SELECT id, IF(texto_buscar RLIKE 'lubricante', 'resequedad', 'alergia') AS molestia
    FROM gold.asistente.textos WHERE tipo = 'ficha' AND texto_buscar RLIKE 'lubricante|alergia|alérgica'
  ) AS f
  JOIN (SELECT DISTINCT ficha, marca, codigo FROM gold.asistente.nombres) AS n ON n.ficha = f.id
  CROSS JOIN pedido WHERE array_contains(temas, 'molestia')
  GROUP BY molestia
  UNION ALL
  SELECT 'coinciden', 'SERVICIOS QUE COINCIDEN', 0,
    concat('Servicios que coinciden: ', array_join(array_sort(collect_list(concat(codigo, ' ', nombre,
      CASE WHEN nombre LIKE '%+%' THEN ' (las dos cosas juntas)' WHEN hay_juntos THEN ' (solo eso)' ELSE '' END))), '; '), '.')
  FROM (SELECT *, max(nombre LIKE '%+%') OVER () AS hay_juntos FROM coinciden) HAVING count(*) > 0
  UNION ALL
  SELECT 'precio' AS tipo, concat('PRECIO:', v.codigo) AS id, 0 AS puesto,
    concat('Precio de ', v.nombre, ' (', v.codigo, ') en plan particular: ', coalesce(concat('S/ ', format_number(v.precio, 2)), 'no tiene precio vigente'), '.') AS texto
  FROM gold.asistente.precios AS v CROSS JOIN pedido
  WHERE array_contains(temas, 'precio')
    AND (v.producto_id IN (SELECT producto_id FROM medidos)
      OR (v.tipo = 'servicio' AND IF(EXISTS (SELECT 1 FROM coinciden), v.codigo IN (SELECT codigo FROM coinciden),
        concat('SERV:', v.codigo) IN (SELECT id FROM ordenados WHERE tipo = 'servicio' AND puesto <= 5))))
  UNION ALL
  SELECT 'stock', concat('STOCK:', codigo), 0,
    concat('Existencias de ', max(nombre_comercial), ' (', codigo, '), corte del ', max(fecha_corte), ': ',
      array_join(array_sort(collect_list(concat(v.almacen, ' ', disponibles, ' disponibles', IF(vencidas > 0, concat(' y ', vencidas, ' vencidas que no se venden'), ''), ', mínimo ', minimo))), '; '), '.')
  FROM gold.asistente.existencias AS v CROSS JOIN pedido
  WHERE array_contains(temas, 'stock') AND producto_id IN (SELECT producto_id FROM medidos) AND contains(v.almacen, pedido.almacen)
  GROUP BY codigo
  UNION ALL
  SELECT 'lotes', concat('LOTES:', codigo), 0,
    concat('Lotes de ', max(nombre_comercial), ' (', codigo, '), corte del ', max(fecha_corte), ', primero el que vence antes: ',
      array_join(transform(array_sort(collect_list(struct(vencido, fecha_vencimiento, v.almacen AS almacen, lote, unidades))),
        x -> concat(x.almacen, ' lote ', x.lote, ' ', x.unidades, ' unidades ', IF(x.vencido, 'VENCIDO el ', 'vence el '), x.fecha_vencimiento)), '; '), '.')
  FROM gold.asistente.lotes AS v CROSS JOIN pedido
  WHERE array_contains(temas, 'lotes') AND producto_id IN (SELECT producto_id FROM medidos) AND contains(v.almacen, pedido.almacen)
  GROUP BY codigo
  UNION ALL
  SELECT 'vencimientos', IF(vencido, 'VENCIDOS', 'POR VENCER'), 0,
    concat(IF(vencido, 'Medicinas ya vencidas, se separan y no se venden', concat('Medicinas que vencen en los próximos ', max(dias), ' días')), ', corte del ', max(fecha_corte), ' (', count(*), ' lotes): ',
      array_join(transform(array_sort(collect_list(struct(fecha_vencimiento, nombre_comercial, codigo, v.almacen AS almacen, lote, unidades))),
        x -> concat(x.nombre_comercial, ' (', x.codigo, ') ', x.almacen, ' lote ', x.lote, ' ', x.unidades, ' unidades ', x.fecha_vencimiento)), '; '), '.')
  FROM gold.asistente.lotes AS v CROSS JOIN pedido
  WHERE array_contains(temas, 'vencimientos') AND es_medicina AND fecha_vencimiento <= date_add(current_date(), dias) AND contains(v.almacen, pedido.almacen)
  GROUP BY vencido
  UNION ALL
  SELECT 'minimos', concat('MINIMOS:', v.almacen), 0,
    concat('Productos por debajo de su mínimo en ', v.almacen, ', corte del ', max(fecha_corte), ': ', count(*), '. ',
      IF(count(*) > 40, 'Estos son 40: ', ''),
      array_join(transform(slice(array_sort(collect_list(struct(disponibles, nombre_comercial, codigo, minimo))), 1, 40),
        x -> concat(x.nombre_comercial, ' (', x.codigo, ') ', x.disponibles, ' de ', x.minimo)), '; '), '.')
  FROM gold.asistente.existencias AS v CROSS JOIN pedido
  WHERE array_contains(temas, 'minimos') AND bajo_minimo AND contains(v.almacen, pedido.almacen)
  GROUP BY v.almacen
  UNION ALL
  SELECT 'movimientos', concat('MOVIMIENTOS:', codigo), 0,
    concat('Movimientos de ', codigo, ' desde el ', max(desde), ': ',
      array_join(transform(slice(array_sort(collect_list(struct(fecha, v.almacen AS almacen, concepto, entradas, salidas))), -60, 60),
        x -> concat(x.fecha, ' ', x.almacen, ' ', x.concepto, ' entran ', x.entradas, ' salen ', x.salidas)), '; '), '.')
  FROM gold.asistente.movimientos AS v CROSS JOIN pedido
  WHERE array_contains(temas, 'movimientos') AND fecha >= desde AND producto_id IN (SELECT producto_id FROM medidos) AND contains(v.almacen, pedido.almacen)
  GROUP BY codigo
  UNION ALL
  -- Quién atiende cada día pedido y sus horas libres.
  SELECT 'agenda', concat('AGENDA:', a.fecha), 0,
    concat('Agenda del ', max(w.nombre), ' ', a.fecha, ', según la última carga: ',
      array_join(transform(array_sort(collect_list(struct(desde, sede, especialidad, medico, hasta, ocupadas, libres, horas, paso))),
        x -> concat(x.especialidad, ' en ', coalesce(x.sede, 'sede sin nombre'), ' con ', coalesce(x.medico, 'médico sin nombre'), ', de ', x.desde, ' a ', x.hasta, ': ',
          IF(x.paso, 'ya pasó', IF(x.libres = 0, 'sin horas libres', concat('horas libres: ', x.libres, ' (', x.horas, ')'))),
          IF(x.ocupadas > 0 AND NOT x.paso, concat('; ocupadas: ', x.ocupadas), ''))), '; '), '.')
  FROM (
    SELECT fecha, sede, especialidad, medico, min(hora) AS desde, max(hora_fin) AS hasta, count_if(NOT libre) AS ocupadas, count_if(libre) AS libres,
      array_join(array_sort(collect_list(IF(libre, hora, NULL))), ', ') AS horas, fecha < current_date() AS paso
    FROM en_agenda GROUP BY ALL
  ) AS a JOIN dia_semana AS w ON w.d = a.fecha
  GROUP BY a.fecha
  UNION ALL
  -- Cuántas citas hay cada día pedido. Sin pacientes.
  SELECT 'citas', concat('CITAS:', c.fecha), 0,
    concat('Citas del ', max(w.nombre), ' ', c.fecha, ', según la última carga: ', sum(citas), ' en total',
      IF(sum(canceladas) > 0, concat(', ', sum(canceladas), ' canceladas'), ''), IF(sum(reprogramadas) > 0, concat(', ', sum(reprogramadas), ' reprogramadas'), ''),
      IF(c.fecha < current_date(), concat(', ', sum(atendidas), ' atendidas y ', sum(no_vinieron), ' no vinieron'), ''), '. Por especialidad: ',
      array_join(array_sort(collect_list(concat(especialidad, ' con ', coalesce(medico, 'médico sin nombre'), ' ', citas, IF(canceladas > 0, concat(' (', canceladas, ' canceladas)'), '')))), '; '), '.')
  FROM en_citas AS c JOIN dia_semana AS w ON w.d = c.fecha
  GROUP BY c.fecha
  UNION ALL
  SELECT 'agenda', 'AGENDA:NADA', 0,
    concat('No hay turnos ', IF(pedido.horario IN ('mañana', 'tarde'), concat('por la ', pedido.horario, ' '), ''), 'registrados ',
      IF(dias.hasta > dias.dia, concat('del ', dias.dia, ' al ', dias.hasta), concat('el ', w.nombre, ' ', dias.dia)),
      IF(array_join(pedido.especialidad, '') <> '', concat(' para ', array_join(pedido.especialidad, ' ')), ''),
      IF(array_join(pedido.medico, '') <> '', concat(' con ', array_join(pedido.medico, ' ')), ''),
      IF(pedido.sede <> '', concat(' en ', pedido.sede), ''), ', según la última carga.')
  FROM pedido CROSS JOIN dias JOIN dia_semana AS w ON w.d = dias.dia
  WHERE array_contains(temas, 'agenda') AND NOT EXISTS (SELECT 1 FROM en_agenda)
  UNION ALL
  SELECT 'citas', 'CITAS:NADA', 0,
    concat('No hay citas registradas ', IF(dias.hasta > dias.dia, concat('del ', dias.dia, ' al ', dias.hasta), concat('el ', w.nombre, ' ', dias.dia)),
      IF(array_join(pedido.especialidad, '') <> '', concat(' para ', array_join(pedido.especialidad, ' ')), ''),
      IF(array_join(pedido.medico, '') <> '', concat(' con ', array_join(pedido.medico, ' ')), ''),
      IF(pedido.sede <> '', concat(' en ', pedido.sede), ''), ', según la última carga: ninguna cancelada.')
  FROM pedido CROSS JOIN dias JOIN dia_semana AS w ON w.d = dias.dia
  WHERE array_contains(temas, 'agenda') AND NOT EXISTS (SELECT 1 FROM en_citas)
)
SELECT tipo, id, puesto, texto FROM textos UNION ALL SELECT tipo, id, puesto, texto FROM datos ORDER BY tipo, puesto, id;
