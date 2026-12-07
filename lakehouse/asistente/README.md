# SGH · Asistente

Una página para que el personal pregunte en español: qué producto sirve, cuánto cuesta, si hay, qué dice una norma o cómo se hace algo en SGH. Responde con sus fuentes. No ve pacientes y no cambia datos.

## Estado

La página funciona en la cuenta de pruebas y en la de producción: responde con fuentes, niega los datos de pacientes y lee la agenda: quién atiende, sus horas libres y cuántas citas hay. Está en `main` y desplegada desde ahí en las dos cuentas.

Medición final, del 7 de diciembre de 2026, ya con la agenda:

| Medición | Resultado | Qué mide |
| --- | --- | --- |
| Manual | 71 de 71 | Los textos encontrados traen lo que hace falta para responder |
| Casos | 73 de 73 | Un juez compara cada respuesta con la esperada |
| Preguntas nuevas | 25 de 25 | Preguntas que no se usaron para ajustar el asistente |
| Ragas: fidelidad | 0,85 | Lo que dice la respuesta está en los textos encontrados (del 5 de diciembre) |
| Ragas: hechos | 0,51 | La respuesta trae, frase por frase, los hechos de la esperada (del 5 de diciembre) |
| Tiempo | Unos 25 a 30 segundos | Una pregunta, con las dos pasadas del modelo, midiendo cuatro a la vez |

Cómo leer las cifras:

- La corrida completa dio 70 de 73; los seis casos de la agenda, bien. Los 3 fallos: el precio particular dicho junto con un seguro, una orden de corregir un conteo que no mostró la norma de conteos, y un aviso fijo que el juez leyó como respuesta vacía. Ahora el programa quita el precio particular cuando cita el convenio, reconoce «conté» como norma y escribe él mismo el aviso de un producto sin ficha; el juez sabe que «no responde» no es una respuesta vacía. Se midieron otra vez esos 3 casos: los 3 bien.
- Ragas mide 46 respuestas, las que responden con textos. La fidelidad baja cuando la respuesta lleva un aviso que escribe el programa, como las señales de alarma, porque ese aviso no está en los textos encontrados. La nota de hechos exige las mismas afirmaciones que la esperada y castiga otra redacción; para decidir si una respuesta es correcta vale el juez.
- Las notas, cada respuesta y su motivo quedan en MLflow, en el experimento `sgh-asistente`.

Hay que tener en cuenta:

- Las normas y los límites son de prueba, escritos para el proyecto: la clínica debe cambiarlos por los suyos.
- Las fichas de los productos salen de fichas públicas de otros países.
- Las instrucciones se ajustaron con los casos; por eso se mide aparte con preguntas nuevas.
- La agenda es la de la última carga: lo reservado después se ve en SGH, y la respuesta lo dice.

Decisiones:

- Para aprobar, el asistente debe acertar el 90 % de las preguntas o más. `medir.py` lo dice al final y, si no llega, termina con error.
- En las cuentas propias, **SGH - Carga completa** corre **SGH - Asistente** al final, para que sus textos y buscadores queden al día con los datos nuevos.

## Cómo responde

```mermaid
flowchart LR
  P["Pregunta"] --> R1["1 · Revisar<br/>¿es un límite?"]
  R1 -->|"sí"| F["Respuesta fija"]
  R1 -->|"no"| E["2 · Entender<br/>temas y búsquedas"]
  E --> B["3 · Buscar<br/>textos y datos"]
  B --> M["4 · Responder"]
  M --> R2["5 · Revisar<br/>precios, códigos, reglas"]
  R2 -->|"hay un fallo"| M
  R2 -->|"está bien"| S["Respuesta<br/>con fuentes"]
```

| Paso | Lenguaje | Qué hace |
| --- | --- | --- |
| Revisar la pregunta | SQL | Mezclas químicas, pérdida de visión, datos de pacientes, dosis y recetas no pasan por el modelo. Son filas de `gold.asistente.reglas` |
| Entender | Modelo | Saca los temas, las búsquedas, el almacén y las fechas: [`entender.md`](app/entender.md) |
| Buscar | SQL | [`contexto.sql`](app/sql/contexto.sql): los tres buscadores, el nombre exacto y los datos del momento |
| Responder | Modelo | Redacta solo con lo encontrado: [`responder.md`](app/responder.md) |
| Revisar la respuesta | SQL y Python | Si hay un precio o un código que no está en los textos, se repite una vez; si sigue, no responde |

LangGraph une los pasos en [`asistente.py`](app/asistente.py). El Python no lleva SQL.

## De dónde sale cada cosa

| Qué | Cómo se lee |
| --- | --- |
| Manual de la web, fichas, normas, límites, servicios y productos | Tres buscadores por significado. Archivos del volumen `bronze.asistente.documentos`, que no están en Git |
| Precio, existencias, lotes, vencimientos, mínimos y movimientos | Vistas de [`datos.sql`](sql/datos.sql), al momento. Cada existencia dice la fecha de su corte |
| Listas de lotes, vencimientos y mínimos | Las escribe el programa, no el modelo |
| Turnos, horas libres y citas | Vistas `agenda` y `citas` de [`datos.sql`](sql/datos.sql), de la última carga. Sin pacientes. Las listas por día las escribe el programa; sin día, pregunta cuál |

## Quién entra

La página mira el correo de quien entra y pide un rol en `gold.seguridad.usuarios`. La app usa su propio usuario, que solo puede leer `gold.asistente` ([`permisos.sql`](sql/permisos.sql)).

## Archivos

| Archivo | Qué hace |
| --- | --- |
| [`sql/manual.sql`](sql/manual.sql) | Manual: Bronze, Silver y Gold |
| [`sql/textos.sql`](sql/textos.sql) | Fichas, normas, límites, servicios y productos |
| [`sql/datos.sql`](sql/datos.sql) | Vistas de precios, existencias y agenda, y quién puede entrar |
| [`sql/reglas.sql`](sql/reglas.sql) | Límites que no dependen del modelo |
| [`notebooks/buscadores.py`](notebooks/buscadores.py) | Crea y pone al día los tres buscadores, uno por uno |
| [`app/`](app) | La página y el asistente |
| [`pruebas/medir.py`](pruebas/medir.py) | Hace todas las preguntas y un juez compara con lo esperado |
| [`pruebas/puntuar.py`](pruebas/puntuar.py) | Notas de Ragas, guardadas en MLflow |

## Modelos

| Para qué | Modelo |
| --- | --- |
| Entender la pregunta y corregir la respuesta | `databricks-gpt-oss-120b` |
| Escribir el borrador, rápido | `databricks-qwen3-next-80b-a3b-instruct` |
| Buscar por significado | `databricks-qwen3-embedding-0-6b` |

Se probaron también `llama-4-maverick` (rápido, pero sigue peor las reglas) y `qwen35-122b-a10b` (más de 60 segundos por respuesta). Con un solo modelo, `gpt-oss-120b` deja partes sin decir; con el borrador del otro, las respuestas salen completas.

## Cómo se mide

```powershell
python lakehouse/asistente/pruebas/medir.py manual <perfil> <warehouse> manual.jsonl
python lakehouse/asistente/pruebas/medir.py casos <perfil> <warehouse> casos.jsonl <preguntas.jsonl>
python lakehouse/asistente/pruebas/puntuar.py <perfil> <nombre> casos.jsonl manual.jsonl
```

`medir.py` aprueba con el 90 % de aciertos o más.

Variables: `MODELO` y `BORRADOR` eligen los modelos. Las preguntas y sus respuestas esperadas no están en Git: usan precios y productos de la clínica.

Cuidado con el cupo: en Free Edition los modelos y el warehouse se detienen al llegar al límite del día. Una medición completa son unas 500 llamadas.

## Despliegue

Es un despliegue aparte (`lakehouse/asistente/databricks.yml`), solo para las cuentas propias: los documentos del volumen no están en Git. Después de desplegar, se corre **SGH - Asistente** una vez.

En una cuenta propia nueva, despliega el asistente antes que el resto: la carga completa de las cuentas propias lo busca por su nombre.

## Job

**SGH - Asistente** corre los cuatro SQL, los buscadores y los permisos. En una cuenta nueva, la primera vez el servidor de búsqueda tarda unos 20 minutos en prepararse; el paso de buscadores lo espera. Los permisos dejan que la app lea solo `gold.asistente` y le dan el rol `caja_farmacia`: sin rol, el filtro de montos le esconde las existencias y los movimientos. Es manual y también es el último paso de **SGH - Carga completa** en las cuentas propias. Free Edition solo actualiza un buscador a la vez.
