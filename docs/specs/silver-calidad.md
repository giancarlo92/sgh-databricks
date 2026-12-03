# Calidad en Silver

## Qué hace

Convierte los textos de Bronze a su tipo, aplica reglas, guarda la historia de 15 tablas y aparta las filas con errores graves.

## Entradas y salidas

| Entrada | Salida |
| --- | --- |
| Lotes confirmados de Bronze | 42 tablas CDC y 47 por lotes en `silver.<módulo>` |
| `contract.json` y `reglas.sql` de cada módulo | `silver.configuracion.cuarentena` |

Jobs: `SGH - Publicar silver.<módulo>`.

## Reglas

- `reject`: la fila va a la cuarentena con su motivo.
- `warn`: la fila se publica con el nombre de la regla en `advertencias`.
- Siempre se comprueba: clave, tipos, campos requeridos, referencias y lote completo.
- Tablas `delta`: se aparta solo la fila con error.
- Tablas `full`: si una fila falla, la tabla conserva su última foto válida.
- SCD 2: solo las columnas indicadas crean una versión nueva.
- Atenciones se publica después de Configuración.
- Si Bronze cambia durante el job, el job falla: no mezcla lotes.
- El SQL que sale de contratos se genera. No se edita a mano.

## Cómo se comprueba

- La tarea `verificar_origen` falla si falta un lote o no está confirmado.
- Contar rechazos por motivo en la cuarentena. Con datos inventados deben aparecer ojos inválidos.
- Ver dos versiones de una tabla SCD 2 después de cargar antes y después de un cambio.

Más detalle: [Silver](../03-silver.md)
