# SGH · Gobierno

El job **SGH - Seguridad** ejecuta una sola tarea SQL, [`sql/seguridad.sql`](sql/seguridad.sql). Administra:

- **Roles:** quién tiene qué rol.
- **Máscaras:** cómo se ocultan los datos personales en Gold.
- **Permisos:** qué capas se comparten.

Es manual. También es un paso de [SGH - Carga completa](../orquestacion/README.md), antes de Gold, porque Gold usa sus funciones.

## Por qué está hecho así

Free Edition no tiene grupos de cuenta, y Unity Catalog no acepta los grupos del workspace en un `GRANT`. [Límites](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations)

| Necesidad | Solución |
| --- | --- |
| Saber el rol de cada persona | La tabla `gold.seguridad.usuarios`. Las máscaras la leen con `current_user()` |
| Ocultar columnas y filas | Máscaras y filtros en el SQL de Gold |
| Dar lectura | `GRANT` a `account users` en cada esquema de Gold, salvo `seguridad`. Las máscaras deciden qué ve cada uno |
| Mostrar u ocultar dashboards | Grupos del workspace `sgh_*`. Los crea el despliegue y sus miembros se agregan a mano |
| Aplicar las máscaras en los dashboards | Se publican sin credenciales del autor: cada persona consulta con su usuario |

Bronze y Silver no se comparten.

## Roles

| Rol | Para quién | Dashboards |
| --- | --- | --- |
| `administrador` | Quien ejecuta el job | Todos |
| `gerencia` | Dirección | Todos |
| `clinico` | Médicos, admisión y agenda | Citas y atenciones, Ausencias, Pacientes y cirugías, Eventos en vivo, Reportes |
| `caja_farmacia` | Caja y farmacia | Caja y recaudación, Farmacia, Reportes |
| `analista` | Análisis | Todos menos Reportes |

Los cuatro grupos pueden usar Genie. Las respuestas respetan el rol de quien pregunta.

## Qué ve cada rol

| Dato | administrador | gerencia | clinico | caja_farmacia | analista |
| --- | --- | --- | --- | --- | --- |
| Nombre del paciente | Completo | Iniciales | Completo | Iniciales | Código `Paciente XXXXXX` |
| Nombres y apellidos por separado | Completos | Inicial | Completos | Inicial | Ocultos |
| Documento | Completo | `*****` y 3 últimos | Completo | `*****` y 3 últimos | Oculto |
| Número de historia | Visible | Visible | Visible | Visible | Oculto |
| Teléfono | Completo | Oculto | Completo | 3 últimos | Oculto |
| Correo | Completo | Oculto | Completo | Parcial | Oculto |
| Dirección | Completa | Oculta | Completa | Oculta | Oculta |
| Nacimiento | Completo | 1 de enero de su año | Completo | 1 de enero de su año | 1 de enero de su año |
| Diagnósticos | Completos | Categoría CIE-10 | Completos | Ocultos | Categoría CIE-10 |
| Nombres del personal | Completos | Completos | Completos | Completos | Abreviados |
| Motivo de consulta (texto original) | Visible | Oculto | Visible | Oculto | Oculto |
| Motivo sin datos personales, y su clasificación | Visible | Visible | Visible | Oculto | Visible |
| Caja, farmacia y pronósticos en S/ | Sí | Sí | Sin filas | Sí | Sí |

**Sin rol** (sin fila en la tabla): no ve datos personales, nombres del personal ni montos.

- El número de historia se deja visible porque es la forma de buscar a un paciente cuando el nombre sale en iniciales.
- El nacimiento sigue siendo una fecha para que los cálculos de edad funcionen.

## Dónde se aplica

| Objeto de Gold | Cómo |
| --- | --- |
| `admision.dim_paciente` | 9 máscaras |
| `personal.dim_profesional` | Máscara en `nombre` |
| `atenciones.fact_actividad_clinica` | 3 máscaras en diagnósticos y procedimientos |
| `centro_quirurgico.cirugias_programadas` y `cirugias_realizadas` | Máscaras en los diagnósticos de cada ojo |
| `economia` (4 vistas) y `farmacia` (5 vistas) | Filtro de filas por montos. `dim_comprobante` también oculta al comprador |
| `predicciones.pronosticos` y `evaluacion` | Filtro de las series en soles |
| `atenciones.motivos_consulta` | Máscaras en el texto y su clasificación |
| `agendamiento_medico.asistencia_citas`, `features_asistencia_paciente` y `eventos.recorrido_citas` | Sin nombres ni montos: no necesitan máscara |

Las vistas métricas, los dashboards y Genie leen estas tablas y heredan la protección.

## Dar un rol

1. Agrega a la persona en *Settings → Identity and access → Users*. En Free Edition **no se puede eliminar después** de la cuenta.
2. Inserta su fila:

   ```sql
   INSERT INTO gold.seguridad.usuarios VALUES ('persona@ejemplo.com', 'caja_farmacia', 'Caja de SEDE NORTE');
   ```

3. Agrégala al grupo de su rol en *Settings → Identity and access → Groups*.

Para quitar el rol, borra la fila y saca a la persona del grupo. Si el grupo está mal, no se exponen datos: mandan las máscaras. Al cambiar de rol hay que **actualizar el dashboard**, porque guarda resultados.

## Probar un rol sin otra persona

```sql
UPDATE gold.seguridad.usuarios SET rol = 'gerencia' WHERE usuario = current_user();
-- revisa consultas o dashboards
UPDATE gold.seguridad.usuarios SET rol = 'administrador' WHERE usuario = current_user();
```

Prueba las máscaras, pero no los permisos de los dashboards: el dueño siempre los ve todos.

## Linaje

El linaje es el camino de una tabla: de Gold a Silver, de Silver a Bronze y de ahí a los archivos. [`sql/linaje.sql`](sql/linaje.sql) lo lee de las tablas de sistema. Ábrelo en el editor SQL y escribe el parámetro `tabla`, por ejemplo `gold.agendamiento_medico.fact_citas`.

En Catalog Explorer se ve como gráfico: abre la tabla → **Lineage** → **See lineage graph**. En las tablas con AUTO CDC el camino se corta, porque pasan por tablas privadas del pipeline.

## Ejecutar

```powershell
databricks bundle run seguridad -p <perfil>
```
