# Gobierno

## Qué hace

Decide quién ve qué. Guarda el rol de cada persona, crea las máscaras y da los permisos de lectura.

## Entradas y salidas

| Entrada | Salida |
| --- | --- |
| `gold.seguridad.usuarios`: usuario, rol y nota | Funciones de máscara y filtro en `gold.seguridad` |
| Grupos `sgh_gerencia`, `sgh_clinico`, `sgh_caja_farmacia` y `sgh_analista` | Acceso a dashboards y Genie |

Job: `SGH - Seguridad`, una tarea SQL.

## Reglas

- Roles: `administrador`, `gerencia`, `clinico`, `caja_farmacia` y `analista`.
- Sin fila en la tabla: no se ven datos personales, nombres del personal ni montos.
- Quien ejecuta el job la primera vez queda como administrador.
- Las máscaras están en las tablas de Gold. Dashboards, vistas métricas y Genie las heredan.
- El rol clínico no recibe filas de caja ni de farmacia.
- Bronze, Silver y `gold.seguridad` no se comparten.
- Los dashboards se publican sin credenciales del autor: cada persona consulta con su usuario.
- El grupo solo abre el dashboard. Los datos dependen de la fila.

## Cómo se comprueba

1. Cambia tu propio rol con un `UPDATE` en `gold.seguridad.usuarios`.
2. Consulta `gold.admision.dim_paciente` y `gold.economia.fact_movimientos_caja`.
3. Vuelve a `administrador`.

Más detalle: [Gobierno](../../lakehouse/gobierno/README.md)
