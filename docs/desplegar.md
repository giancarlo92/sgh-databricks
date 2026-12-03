# Desplegar SGH en tu cuenta

Esta guía pone SGH en marcha en una cuenta de Databricks Free Edition, con datos inventados. No necesitas ninguna base de datos.

## 1. Requisitos

| Necesitas | Para qué |
| --- | --- |
| Una cuenta de [Databricks Free Edition](https://docs.databricks.com/aws/en/getting-started/free-edition) | Donde se instala todo. Trae el SQL warehouse `Serverless Starter Warehouse`, que usa el proyecto |
| [CLI de Databricks](https://docs.databricks.com/aws/en/dev-tools/cli/install) 1.16 o superior | Desplegar y ejecutar |
| Python 3.12, disponible como `python` | Correr el script de despliegue |
| [GitHub CLI](https://cli.github.com) (`gh`), opcional | Solo para desplegar desde GitHub Actions |

Lo mejor es usar una cuenta vacía. El script se detiene si la cuenta ya tiene SGH cargado de otra forma ([El candado](#10-el-candado)).

## 2. Conecta tu cuenta

`<tu-dirección>` es la dirección de tu workspace, la que ves en el navegador. `<perfil>` es un nombre corto que eliges tú.

```powershell
databricks auth login --host <tu-dirección> -p <perfil>
```

## 3. Despliega

Desde la carpeta del repositorio:

```powershell
python scripts/desplegar.py -p <perfil>
```

El script hace esto, en orden:

1. Revisa el candado.
2. Crea los catálogos `bronze`, `silver` y `gold` con sus esquemas.
3. Crea los grupos `sgh_gerencia`, `sgh_clinico`, `sgh_caja_farmacia` y `sgh_analista`.
4. Despliega los jobs, los pipelines, los volúmenes y los dashboards.

Se puede repetir sin daño. La primera vez deja fuera el espacio de Genie, porque Genie necesita tablas que todavía no existen.

`-p <perfil>` va siempre primero. Hay dos opciones que no despliegan nada:

```powershell
python scripts/desplegar.py -p <perfil> --revisar
python scripts/desplegar.py -p <perfil> --validar
```

También hay un comando que hace todo de una vez: despliega, carga, aplica las métricas y agrega Genie.

```powershell
python scripts/desplegar.py -p <perfil> --cargar
```

`--revisar` dice si el candado deja desplegar. `--validar` comprueba que la definición sea correcta.

## 4. Carga los datos

Ejecuta el job **SGH - Carga completa**. En Databricks: *Jobs & Pipelines* → *SGH - Carga completa* → *Run now*. O con la CLI:

```powershell
databricks bundle run carga_completa -p <perfil>
```

Son 21 pasos, uno tras otro: Bronze, Silver, eventos, seguridad, Gold, pronósticos y motivos de consulta. Si un paso falla, los siguientes no corren. Puedes volver a ejecutarlo: no duplica filas.

## 5. Métricas y Genie

Las vistas métricas tienen su propio job. Ejecútalo después de la primera carga y cuando cambie una definición. Luego despliega otra vez para que entre Genie.

```powershell
databricks bundle run metricas -p <perfil>
python scripts/desplegar.py -p <perfil>
```

Para comprobar Gold, ejecuta el job **SGH - Verificación gold**:

```powershell
databricks bundle run verificacion -p <perfil>
```

## 6. Mira el resultado

- **Dashboards:** en *Dashboards*, los que empiezan con `SGH ·`. Si ves datos viejos, pulsa actualizar: los dashboards guardan resultados.
- **Genie:** el espacio `SGH · Pregunta a Gold`.

Los dashboards abren con un rango de fechas de 2026 (Ausencias, desde agosto de 2026). Si tus datos son de otras fechas, cambia el filtro **Fechas**.

## 7. Más meses de datos

Por defecto se inventan 3 meses. El inicio se fija en la **primera carga** y ya no cambia. Por eso `meses` se elige antes de desplegar y cargar por primera vez:

```powershell
$env:BUNDLE_VAR_meses = "6"
python scripts/desplegar.py -p <perfil>
Remove-Item Env:BUNDLE_VAR_meses
```

| Variable | Valor inicial | Qué hace |
| --- | --- | --- |
| `meses` | `3` | Cuántos meses de 30 días hacia atrás se inventan. Solo cuenta en la primera carga |
| `corte` | vacío | Fecha de la carga, `AAAA-MM-DD`. Vacío significa hoy (hora de Lima) |

- **El valor se guarda en el job al desplegar.** Si despliegas otra vez sin la variable, vuelve el valor inicial. Para dejarlo fijo, o si usas GitHub Actions, cambia el `default` en [`databricks.yml`](../databricks.yml).
- **Usa 3 meses o más.** Con menos, el paso de pronósticos puede no tener historia suficiente.
- **`corte` nunca retrocede.** No puede ser anterior al de la última carga ni al inicio de los datos.

## 8. Cargas siguientes

Vuelve a ejecutar **SGH - Carga completa**.

| Cuándo | Qué pasa |
| --- | --- |
| El mismo día | 0 cambios: los datos inventados son repetibles y las huellas coinciden |
| Otro día | Llegan citas, pagos y ventas nuevas, y correcciones de filas anteriores |

Para ver los cambios sin esperar, despliega con un `corte` futuro y carga otra vez:

```powershell
$env:BUNDLE_VAR_corte = "<AAAA-MM-DD>"
python scripts/desplegar.py -p <perfil>
databricks bundle run carga_completa -p <perfil>
Remove-Item Env:BUNDLE_VAR_corte
```

Después, la siguiente carga tiene que usar ese corte o uno posterior.

## 9. Roles

El job **SGH - Seguridad** es parte de la carga completa. Crea la tabla `gold.seguridad.usuarios` y las máscaras, y deja como `administrador` a quien lo ejecuta. También se puede correr solo:

```powershell
databricks bundle run seguridad -p <perfil>
```

Para dar acceso a otra persona:

1. Agrégala al workspace en *Settings → Identity and access → Users*. En Free Edition **no se puede eliminar después** de la cuenta.
2. Dale un rol en el editor SQL:

   ```sql
   INSERT INTO gold.seguridad.usuarios VALUES ('persona@ejemplo.com', 'gerencia', 'Dirección');
   ```

3. Agrégala al grupo de su rol en *Settings → Identity and access → Groups*. El grupo abre los dashboards; la fila decide qué datos ve.

Roles: `administrador`, `gerencia`, `clinico`, `caja_farmacia` y `analista`. [Qué ve cada rol](../lakehouse/gobierno/README.md#qué-ve-cada-rol)

## 10. El candado

`desplegar.py` elige de dónde salen los datos según la cuenta:

| Cuenta | Destino | Datos |
| --- | --- | --- |
| Su dirección está en el archivo `.sgh-cuentas-propias` de tu carpeta personal | `base` | Los de tu base, por el conector |
| Cualquier otra | `sintetico` | Inventados |

Ese archivo no va en el repositorio. Si no existe, siempre son datos inventados.

El candado evita mezclar las dos fuentes. Son dos revisiones:

| Dónde | Qué comprueba |
| --- | --- |
| Al desplegar | Si la cuenta ya tiene SGH desplegado de otra forma o con la otra fuente de datos, se detiene. `databricks bundle deploy` a secas también se detiene: siempre se usa `desplegar.py` |
| Al cargar | Si el volumen ya tiene lotes de otra fuente, la carga de datos inventados se detiene sin escribir nada |

## 11. GitHub Actions (opcional)

Con tu copia del repositorio en GitHub, cada cambio se revisa y se despliega solo.

| Flujo | Cuándo | Qué hace |
| --- | --- | --- |
| [`validar.yml`](../.github/workflows/validar.yml) | En cada pull request | Busca datos sensibles, corre las pruebas, comprueba que el código compile y valida el despliegue. Si el cambio viene de un fork, no recibe las claves y no valida el despliegue |
| [`desplegar.yml`](../.github/workflows/desplegar.yml) | Al entrar un cambio a `main`, o a mano | Busca datos sensibles, corre las pruebas y despliega. A mano, además puede hacer la carga completa: `gh workflow run desplegar.yml -f cargar=true` |

Se configura una vez, con `gh` ya conectado a tu cuenta:

```powershell
python scripts/configurar_github.py -p <perfil>
```

El script muestra el repositorio y la cuenta, y pide escribir `SI`. Después:

- Guarda los secretos `DATABRICKS_HOST` y `DATABRICKS_TOKEN`. La clave pasa directo a GitHub: no se muestra ni se guarda en tu equipo.
- En un repositorio público, protege `main`: exige la revisión `validar` y no deja forzar ni borrar la rama.
- Si la cuenta es propia, exige un repositorio privado: su clave nunca va a uno público.
- Deja los flujos con permiso de solo lectura y pide aprobación a colaboradores externos.

**La clave dura 90 días.** Para renovarla, corre el mismo comando.

## 12. Límites de Free Edition

| Límite | Qué significa aquí |
| --- | --- |
| Un job a la vez | No ejecutes otro job durante la carga completa |
| Cupo de objetos en Unity Catalog | Usa una cuenta sin otros proyectos grandes |
| Cupo diario de cómputo | Si se agota, espera al día siguiente y repite la carga |
| Uso diario de AI Functions | El job de motivos envía hasta 1000 textos nuevos por corrida. Lo que falte entra en la siguiente |
| Sin grupos de cuenta | Los roles están en una tabla. Los miembros de los grupos se agregan a mano |

[Límites oficiales](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations)

## Si algo falla

| Mensaje | Qué hacer |
| --- | --- |
| `Falta el SQL warehouse «Serverless Starter Warehouse»` | Crea un SQL warehouse con ese nombre |
| `Esta cuenta ya tiene SGH desplegado de otra forma` | Usa otra cuenta |
| `Despliega con: python scripts/desplegar.py -p <perfil>` | Ejecutaste `bundle deploy` directo. Usa el script |
| `El corte no puede ser anterior al de la última carga` | Usa un `corte` igual o posterior, o vacío |
