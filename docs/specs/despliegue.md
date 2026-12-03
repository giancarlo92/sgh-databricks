# Despliegue

## Qué hace

Instala SGH completo en una cuenta de Databricks con un comando. También puede hacerlo GitHub Actions.

## Entradas y salidas

| Entrada | Salida |
| --- | --- |
| Un perfil de la CLI, o `DATABRICKS_HOST` y `DATABRICKS_TOKEN` | Catálogos, esquemas, grupos, jobs, pipelines, volúmenes, dashboards y Genie |
| Variables `meses` y `corte` | Parámetros de los jobs de ingesta |

Código: [`desplegar.py`](../../scripts/desplegar.py), [`databricks.yml`](../../databricks.yml) y [`preparar_catalogos.sql`](../../lakehouse/preparar_catalogos.sql).

## Reglas

- Dos destinos: `base` en las cuentas propias y `sintetico` en las demás. Lo elige el script, no la persona.
- Sin `desplegar.py` no se despliega: `bundle deploy` directo se detiene.
- Candado: si la cuenta ya tiene SGH de otro despliegue, se detiene sin cambiar nada.
- La primera vez deja fuera Genie. Entra cuando existen las vistas métricas.
- Se puede repetir sin daño.
- Desplegar no carga datos. Solo se cargan con `--cargar` o con el botón de GitHub: nada tiene horario.
- La clave de una cuenta propia solo se guarda en un repositorio privado. En uno público, `main` está protegida.
- La clave de GitHub dura 90 días.
- Los registros de GitHub ocultan la dirección de la cuenta y el usuario.

## Cómo se comprueba

| Comando | Qué comprueba |
| --- | --- |
| `python scripts/desplegar.py -p <perfil> --revisar` | El candado |
| `python scripts/desplegar.py -p <perfil> --validar` | La definición completa |
| `python scripts/revisar_sensible.py` | Que no haya claves, correos ni direcciones en Git |

Paso a paso: [Desplegar](../desplegar.md)
