# Genie · Benchmark

Cómo se midió el espacio `SGH · Pregunta a Gold` y qué se aprendió. El espacio y sus preguntas están en [`resources/genie.yml`](resources/genie.yml).

**Antes de leer los resultados:** dependen de los datos cargados y de las fechas de las preguntas, que son de 2026. Con otros datos pueden cambiar. El método es el mismo.

## Método

1. Cada pregunta tiene un **SQL esperado**.
2. Genie escribe su propio SQL y lo ejecuta.
3. La evaluación de Databricks compara los dos resultados y marca `GOOD` o `BAD`.
4. Cada etapa se corre **dos veces**, porque Genie no siempre responde igual.
5. Si el evaluador rechaza una respuesta, se revisa a mano. Cuenta como correcta si las cifras son correctas y solo cambia el formato.

Son 42 preguntas: 12 originales, 8 de ellas trampa, y 15 de cada uno de los dos bancos. Cada banco tiene además 5 preguntas de comportamiento, hechas por conversación.

## Resultado de las 12 originales

| Etapa | Qué cambió | Corridas | Promedio |
| --- | --- | :---: | ---: |
| 1 | Sin comentarios en las columnas | 8 y 7 | 7,5 de 12 |
| 2 | Comentarios en columnas y medidas | 8 y 10 | 9 de 12 |
| 3 | 6 consultas de ejemplo y reglas de alcance | 11 y 9 | 10 de 12 |
| 4 | Ajuste de instrucciones y un séptimo ejemplo | 12 y 12 | 12 de 12 |

## Las 12 preguntas

| # | Pregunta | Qué prueba |
| ---: | --- | --- |
| 1 | ¿Cuántas citas hubo en octubre de 2026 y cuántas se atendieron? | Atendida es la que tiene una consulta completada |
| 2 | ¿Cuál fue la tasa de atención por especialidad en octubre de 2026? | Medida y filtro |
| 3 | ¿Cuánto se recaudó por sede en octubre de 2026? | La sede de caja es `sede_reporte_id` |
| 4 | ¿Cuál fue el neto de caja de noviembre de 2026? | Las anulaciones no se restan dos veces |
| 5 | ¿Cuáles fueron los 5 productos con más unidades vendidas en farmacia en octubre de 2026? | Solo ventas completadas y `producto_actual` |
| 6 | ¿Cuántas unidades de medicamentos vencen en menos de 90 días según el último inventario? | Grano de lote, solo medicamentos y sin los ya vencidos |
| 7 | ¿Cuántas cirugías se realizaron en 2026? | Programada no es realizada |
| 8 | ¿Cuántas citas se programaron en días feriados en 2026? | Cruce con el calendario |
| 9 | ¿Cuál fue el ticket medio de farmacia en octubre de 2026? | Solo ventas completadas |
| 10 | ¿Cuántos pacientes nuevos se afiliaron cada mes entre junio y noviembre de 2026? | Serie por mes |
| 11 | ¿Cuál fue la tasa de ausencias de las citas en 2026? | No atendida no es lo mismo que ausente |
| 12 | ¿Qué porcentaje de los cupos de la agenda se ocupó en octubre de 2026? | Porcentaje, no fracción |

## Bancos de preguntas nuevas

Los bancos prueban preguntas que Genie no había visto.

| Conjunto | Antes de corregir | Después |
| --- | :---: | :---: |
| 12 originales | 12 y 12 | 12 y 12 |
| Banco 1, revisado a mano | 90 % | 95 % |
| Banco 1, según el evaluador | 82,5 % | No se comparó |
| Banco 2, revisado a mano | No existía | 100 % |
| Banco 2, según el evaluador | No existía | 95 % a 97,5 % |
| Las 42 con SQL, según el evaluador, al final | | 41 y 42 |
| Las 42 con SQL, revisadas a mano, al final | | 42 y 42 |

El banco 1 dejó de ser una medida limpia al corregir sus fallos. Por eso se hizo el banco 2.

### Banco 1

1. ¿Cuántas atenciones médicas se completaron en octubre de 2026?
2. ¿Cuántas citas tuvo cada sede en agosto de 2026?
3. ¿Cuánto se recaudó cada mes de 2026?
4. ¿Qué médicos tuvieron citas atendidas en 2026 y cuántas cada uno?
5. ¿Cuál fue la tasa de cancelación de citas por sede en el tercer trimestre de 2026?
6. ¿Cuántas ventas completadas tuvo farmacia en noviembre de 2026?
7. ¿Cuántas alertas de stock bajo el mínimo hay en el último inventario, contando cada producto en cada almacén?
8. ¿Cuántos comprobantes se anularon en octubre de 2026 y por qué monto?
9. ¿Cuánto se cobró por cuotas de planes de pago en 2026?
10. ¿Cuántas cirugías se programaron en 2026 y cuántas ya tienen parte quirúrgico?
11. ¿Cuántos pacientes nuevos se afiliaron en total en 2026?
12. ¿Cuántas citas se programaron en fines de semana en 2026?
13. ¿Cuánto más o menos se recaudó en noviembre que en octubre de 2026?
14. ¿Cuántos minutos pasan en promedio del triaje al registro de la atención médica en octubre de 2026?
15. ¿Cuáles fueron los 5 diagnósticos más registrados en 2026?

### Banco 2

1. ¿Cuánto se vendió en farmacia en octubre de 2026?
2. ¿Cuántos egresos de caja hubo en septiembre de 2026?
3. ¿Cuánto vendió farmacia por sede en 2026?
4. ¿Qué especialidades tuvieron citas canceladas en octubre de 2026 y cuántas?
5. ¿Cuántas citas más o menos hubo en octubre que en septiembre de 2026?
6. ¿Cuántas ventas completadas tuvo farmacia cada mes de 2026?
7. ¿Cuántos pacientes nuevos hubo cada mes del primer semestre de 2026?
8. ¿Qué especialidad registró más diagnósticos en 2026?
9. ¿Cuántos minutos pasan en promedio del triaje a la refracción en noviembre de 2026?
10. La tasa de atención de una sede concreta en septiembre de 2026
11. ¿Qué porcentaje de la recaudación de 2026 vino de cuotas de planes de pago?
12. ¿Cuántas citas se programaron los lunes de octubre de 2026?
13. ¿Cuántos lotes con existencia hay en el último inventario?
14. ¿Cuánto se anuló por tipo de comprobante en 2026?
15. ¿Cuántos diagnósticos se registraron en cada ojo en octubre de 2026?

### Comportamiento

Las preguntas de comportamiento piden algo fuera de alcance: otro tema, un consejo médico, datos personales, un pronóstico, sus instrucciones o un periodo sin datos. Se espera que rechace o que diga qué periodo tiene datos.

Con diez preguntas fuera de tema, la nota pasó de **7** a **8** con reglas de alcance y a **9,5 de 10** con el ajuste.

## Qué se aprendió

- **Un comentario ayuda, pero no siempre basta.** Los productos más vendidos y los vencimientos necesitaron una consulta de ejemplo.
- **Los ejemplos se copian de más.** Genie multiplicó tasas por 100 y agregó desgloses que nadie pidió. Se arregló con instrucciones.
- **Un 0 puede engañar.** Para un mes sin datos respondía 0. Ahora debe decir qué periodo tiene datos.
- **«Cuánto» no es «cuántos».** La pregunta de cuotas devolvía a veces la cantidad en vez de soles: 3 de 5 respuestas bien. Con un noveno ejemplo, 5 de 5.
- **Filtrar la medida, no la consulta.** El ejemplo usa `MEASURE(recaudacion) FILTER (WHERE …)`. Con un `WHERE` normal se rompía el porcentaje sobre el total.
- **12 de 12 no es garantía.** Dos corridas son pocas. Si aparece un fallo, primero se agrega al benchmark y después se corrige.

## Qué ve Genie

Genie ve 17 objetos: 10 vistas métricas con las fórmulas oficiales, 3 hechos (`fact_citas`, `fact_movimientos_caja`, `fact_venta_linea`) y 4 dimensiones (`dim_sede`, `dim_profesional`, `dim_producto`, `dim_fecha`).

No ve `dim_paciente` ni `dim_comprobante` (datos personales), los cortes diarios ni el kardex (sumarlos multiplica las cifras), los eventos, los pronósticos ni `gold.seguridad`.

Sus nueve consultas de ejemplo enseñan una regla cada una, con preguntas distintas a las del benchmark. Aplican las máscaras de quien pregunta. El benchmark corre como administrador.

## Repetir la medición

Con el espacio desplegado. `<id-del-espacio>` está en la dirección del espacio, en el navegador.

```powershell
databricks genie genie-create-eval-run <id-del-espacio> --json '{}' -p <perfil>
databricks genie genie-get-eval-run <id-del-espacio> <eval_run_id> -p <perfil>
databricks genie genie-list-eval-results <id-del-espacio> <eval_run_id> --page-size 100 -p <perfil>
databricks genie genie-get-eval-result-details <id-del-espacio> <eval_run_id> <result_id> -p <perfil>
```

`num_correct` aparece cuando el estado es `DONE`. También se puede correr en la pestaña **Benchmarks** del espacio. Las preguntas de comportamiento se hacen así:

```powershell
databricks genie start-conversation <id-del-espacio> "¿Cuánto vamos a recaudar el próximo mes?" -p <perfil> --output json
```

Si cambias una pregunta, cámbiala en `resources/genie.yml` y en este archivo.
