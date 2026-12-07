# Asistente

## Qué hace

Responde en español al personal de admisión, caja, farmacia y óptica: qué producto sirve, cuánto cuesta, si hay, qué dice una norma y cómo se hace algo en SGH. Cada respuesta lleva sus fuentes. No ve pacientes, no receta y no cambia datos.

## Entradas y salidas

| Entrada | Dónde está | Cómo se lee |
| --- | --- | --- |
| Manual de la web | Volumen `bronze.asistente.documentos` | Buscador por significado |
| Fichas, normas y límites | El mismo volumen | Buscador por significado |
| Productos y servicios | `gold.farmacia.dim_producto`, `gold.configuracion.dim_servicio` | Buscador y nombre exacto |
| Precios, existencias, lotes, vencimientos, mínimos y movimientos | Vistas de `gold.asistente` | SQL al momento |

Salida: la respuesta, una acción (`responde`, `pregunta`, `no responde`, `deriva`) y sus fuentes. Página: la app `sgh-asistente`. Job: `SGH - Asistente`.

## Reglas

- Antes del modelo, una tabla de reglas detiene lo que no se responde: químicos en el ojo, pérdida de visión, datos de pacientes, recetas y dosis, pedidos de saltarse las reglas.
- Solo usa lo que encontró. Un precio o un código que no está en sus textos hace repetir la respuesta una vez; si sigue, no responde.
- Lo exacto lo escribe el programa, no el modelo: la agenda; listas de lotes, vencimientos y mínimos; existencias; las lunas y monturas que cumplen lo pedido; los servicios que coinciden; los productos que alivian una molestia leve; el texto de la norma citada.
- Una orden de cambiar datos no pasa por el modelo: se niega y se muestra la norma.
- Una molestia leve sigue la norma de farmacia: primero las señales de alarma, luego los lubricantes de sus fichas, y el químico farmacéutico confirma.
- La agenda se lee de la última carga: quién atiende, horas libres y cuántas citas hay, sin pacientes. Lo escribe el programa y avisa que lo reservado después se ve en SGH.
- Solo entra quien tiene un rol en `gold.seguridad.usuarios`. La app solo puede leer `gold.asistente`.

## Modelos

| Para qué | Modelo |
| --- | --- |
| Entender la pregunta y corregir la respuesta | `databricks-gpt-oss-120b` |
| Escribir el borrador | `databricks-qwen3-next-80b-a3b-instruct` |
| Buscar por significado | `databricks-qwen3-embedding-0-6b` |
| Juez de las pruebas | `databricks-gpt-oss-120b` |

En Free Edition los modelos y el warehouse tienen un cupo diario. Una medición completa hace unas 500 llamadas al modelo: no conviene repetirla muchas veces el mismo día.

## Estado

| Hecho | Pendiente |
| --- | --- |
| Manual, fichas, normas, límites, servicios y productos en sus buscadores | |
| Vistas al momento, agenda y tabla de reglas | |
| Página `sgh-asistente`, en `main` y desplegada en la cuenta de pruebas y en la de producción, con su usuario propio | |
| Juez, casos, preguntas nuevas, Ragas y MLflow; aprueba con el 90 % de aciertos | |
| En las cuentas propias, la carga completa corre **SGH - Asistente** al final | |

Medición final (7 de diciembre de 2026, con la agenda): manual 71 de 71, casos 73 de 73 (70 en la corrida completa y los 3 restantes tras corregirlos), preguntas nuevas 25 de 25, unos 25 a 30 segundos por respuesta. Ragas, del 5 de diciembre: 0,85 de fidelidad y 0,51 de hechos. Las normas y los límites son de prueba.

## Cómo se comprueba

- `pruebas/medir.py manual`: ¿los textos encontrados traen lo que hace falta para responder cada pregunta del manual?
- `pruebas/medir.py casos`: hace cada pregunta y un juez compara con la respuesta esperada.
- Un juego aparte de preguntas que no se usaron para ajustar el asistente mide si generaliza.
- `pruebas/puntuar.py`: notas de Ragas (fidelidad a los textos y hechos de la respuesta esperada), guardadas en MLflow.

Más detalle: [Asistente](../../lakehouse/asistente/README.md)
