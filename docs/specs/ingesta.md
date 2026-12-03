# Ingesta

## Qué hace

Lleva las 110 tablas de SGH desde su fuente hasta Bronze, en lotes que se pueden comprobar y repetir. Sirve igual para las dos fuentes: datos inventados o una base PostgreSQL.

## Entradas y salidas

| Entrada | Salida |
| --- | --- |
| Pedido del job en `bronze.<módulo>.ingesta` | Un JSONL por tabla, huellas y recibo en el volumen |
| Contrato del módulo (`datagen/conector/contracts`) | Tablas `bronze.<módulo>.<tabla>` |

Jobs: `SGH - Ingesta bronze.<módulo>`, uno por módulo, con tres tareas: pedir, cargar y confirmar.

## Reglas

- Modo `full` (78 tablas): llega la tabla entera. Modo `delta` (32): solo altas, cambios y bajas.
- Los cambios se detectan comparando la huella de cada fila con la del último lote **confirmado**.
- Todo se guarda como texto, sin recortar columnas.
- Cada escritura en Delta lleva un identificador por lote: un reintento no duplica filas.
- Un lote se confirma solo si cuadran las filas, no hay claves repetidas y `_rescued_data` está vacío.
- Un volumen recibe lotes de una sola fuente.
- Los jobs son manuales. Se ejecuta un módulo a la vez.

## Cómo se comprueba

- `python -m unittest discover -s tests`, con `PYTHONPATH=datagen/conector`.
- La tarea `confirmar_lotes` falla si algo no cuadra.
- Una segunda carga el mismo día con datos inventados da 0 cambios en las tablas `delta`.

Más detalle: [Bronze](../02-bronze.md)
