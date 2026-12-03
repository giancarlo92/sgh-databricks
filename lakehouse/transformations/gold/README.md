# Gold

El pipeline `SGH - gold` es SQL de Lakeflow, sin servidor y a demanda. Publica 31 vistas materializadas y una vista de eventos. Tablas, grano y reglas: [Gold](../../../docs/04-gold.md).

## Carpetas

| Ruta | Contenido |
| --- | --- |
| [`sql/`](sql) | Las vistas materializadas por módulo, con sus máscaras, tipos y comentarios |
| [`sql/features.sql`](sql/features.sql) | La regla única de asistencia y la feature table |
| [`metric_views/`](metric_views) | 14 vistas métricas con 64 medidas |
| [`ia/motivos_consulta.sql`](ia/motivos_consulta.sql) | Motivos de consulta con AI Functions |
| [`inicio/`](inicio) | 9 consultas, una por gráfico de inicio |
| [`reportes/`](reportes) | 10 consultas, una por reporte |
| [`consultas/`](consultas) | Consultas a una fecha: afiliaciones, cuotas, features y suspensiones |
| [`verification.sql`](verification.sql) | 103 pruebas. Falla si una da ERROR |
| [`verificar_metricas.sql`](verificar_metricas.sql) | Consulta las 64 medidas |
| [`muestra.sql`](muestra.sql) y [`notebooks/`](notebooks) | Ejecutan las consultas de inicio y reportes con valores de muestra |

Cada columna tiene un comentario que dice qué es y cuándo usarla. Los dashboards y Genie dependen de ellos.

## Jobs

| Job | Clave | Qué hace |
| --- | --- | --- |
| SGH - Métricas gold | `metricas` | Crea las vistas métricas, un archivo por tarea |
| SGH - Verificación gold | `verificacion` | Pruebas, medidas y consultas |
| SGH - Motivos de consulta | `motivos` | Clasifica los motivos nuevos. Parámetro `max_textos` (1000) |

## Ejecutar

Desde la raíz:

```powershell
databricks bundle run sgh_gold -p <perfil>
databricks bundle run metricas -p <perfil>
databricks bundle run verificacion -p <perfil>
```

`SGH - Seguridad` debe haber corrido antes: Gold usa sus máscaras.

## Motivos de consulta con AI Functions

El motivo de consulta es texto libre. El job lo convierte en `gold.atenciones.motivos_consulta`, una fila por anamnesis con texto.

| Columna | Función | Qué guarda |
| --- | --- | --- |
| `categoria` | `ai_classify` | El motivo principal, entre 8 categorías |
| `ojo` | `ai_extract` | Derecho, izquierdo o ambos. Vacío si no se dice |
| `desde` | `ai_extract` | Hace cuánto empezó |
| `motivo_anonimizado` | `ai_mask` | El texto con datos personales tapados |

Ejemplos inventados:

| Motivo | `categoria` | `ojo` | `desde` |
| --- | --- | --- | --- |
| Ardor y lagrimeo en OI hace 2 semanas | Ojo rojo o irritado | izquierdo | hace 2 semanas |
| Visión borrosa de lejos AO desde hace 6 meses | Visión borrosa | ambos | hace 6 meses |
| Le cayó una esquirla en el OD | Cuerpo extraño o golpe | derecho | |

### Decisiones

- **Minúsculas para `ai_mask`.** En mayúsculas confundía síntomas con nombres.
- **Categorías con descripción y un esquema para el ojo.** Con etiquetas sueltas la respuesta era menos precisa.
- **Solo textos nuevos.** Cada texto distinto se envía una vez y los repetidos reutilizan el resultado. Si la IA falla con uno, se reintenta en la siguiente corrida.
- **Tabla, no vista.** Una vista llamaría a la IA en cada consulta.
- **Máscaras en el `CREATE TABLE`.** La tabla nace protegida.
- **Corre como administrador.** Necesita leer el texto completo para reutilizar resultados.

Para una prueba pequeña:

```powershell
databricks bundle run motivos -p <perfil> --params max_textos=20
```

## Fechas

El pipeline trabaja en UTC y el día operativo es el de `America/Lima`. Cuando hay historia SCD 2, se usa el intervalo `[desde, hasta)`. Los saldos de cuotas y los cortes de stock se consultan para **una sola** fecha.
