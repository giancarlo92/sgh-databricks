# Datos inventados

## Qué hace

Inventa con SQL una clínica oftalmológica: pacientes, citas, atenciones, cirugías, caja y farmacia. Ningún dato viene de una persona.

Solo se usa en cuentas que no son propias: una cuenta propia lee la base.

## Entradas y salidas

| Entrada | Salida |
| --- | --- |
| `meses` (3 por defecto) y `corte` (vacío = hoy) | Un lote completo por módulo, con los contratos de la ingesta |

Código: [`fuente_sintetica.py`](../../datagen/conector/fuente_sintetica.py) y [`sintetica/*.sql`](../../datagen/conector/sintetica).

| Contenido | Cantidad |
| --- | --- |
| Sedes | 4: SEDE NORTE, SEDE CENTRO, SEDE SUR y SEDE LAGO |
| Especialidades | 10 |
| Personal | 33: 14 médicos, 6 cajeros, 4 de admisión, 4 optómetros, 4 de farmacia y 1 administrador |
| Pacientes | 300 al inicio y 15 nuevos por día |
| Productos | 90 |

## Reglas

- **Repetible:** el azar sale de una función hash. El mismo día da las mismas filas.
- El inicio se fija en la primera carga y no cambia. `meses` ya no cuenta después.
- `corte` no puede retroceder ni ser anterior o igual al inicio.
- Los hechos llegan hasta el día anterior al corte. La agenda sigue 14 días más.
- Los feriados de Perú no tienen agenda. Las horas van en UTC.
- **Errores a propósito**, para ver la calidad de datos:

| Error | Qué pasa en Silver |
| --- | --- |
| Ojo inválido, cirugía que termina antes de empezar | Cuarentena |
| Triaje faltante o tardío, saldo negativo, venta que no cuadra | Advertencia |
| Pacientes repetidos, documentos o sexo vacíos | Se publican: hay que tratarlos al analizar |

- **Correcciones a propósito:** teléfonos que cambian, citas que llegan tarde, stock mínimo (día 45) y precio de la tomografía (día 60).

## Cómo se comprueba

- Dos cargas del mismo día: la segunda no trae cambios.
- Al avanzar el día llegan citas y pagos nuevos.
- Se detiene si una tabla trae columnas fuera del contrato o si el volumen tiene otra fuente.
