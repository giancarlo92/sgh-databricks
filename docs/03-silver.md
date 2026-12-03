# 03 · Silver

Silver toma los lotes de Bronze y los deja listos para usar: cada columna con su tipo, una fila por clave, reglas de calidad y, donde hace falta, la historia de cambios.

## Qué publica

| Tipo de tabla | Cantidad | Cómo se actualiza |
| --- | ---: | --- |
| CDC | 42 | Pipeline de Lakeflow con AUTO CDC. Aplica altas, cambios y bajas |
| Por lotes | 47 | El job reconstruye la tabla desde el último lote válido |
| Cuarentena | 1 | `silver.configuracion.cuarentena`, para todos los módulos |
| Eventos | 2 | El [pipeline de eventos](../lakehouse/transformations/eventos/README.md) |

Tablas CDC por módulo: admisión 1, agendamiento médico 3, atenciones 8, centro quirúrgico 4, configuración 6, economía 9, farmacia 9 y personal 2.

Entre las tablas por lotes hay siete derivadas. Reúnen o comparan otras tablas:

| Módulo | Tablas derivadas |
| --- | --- |
| Atenciones | `historial_atenciones` |
| Farmacia | `historial_ventas`, `alertas_venta`, `cortes_stock`, `stock_por_corte` |
| Economía | `alertas_conciliacion` |
| Centro quirúrgico | `alertas_suspension` |

## El job de cada módulo

Hay ocho jobs `SGH - Publicar silver.<módulo>` (en la CLI, `publicar_<módulo>`). Cada uno tiene tres tareas:

| Tarea | Qué hace |
| --- | --- |
| `verificar_origen` | Comprueba que Bronze tenga un lote confirmado y completo |
| `actualizar_cdc` | Ejecuta el pipeline `SGH - silver.<módulo>` |
| `publicar_delta` | Publica las tablas por lotes y los rechazos |

Si Bronze cambia a mitad del proceso, el job se detiene. Así todas las tablas de un módulo salen del mismo lote. **Atenciones necesita Configuración** ya publicada, porque valida especialidades, consultorios y diagnósticos.

## Historia: SCD 1 y SCD 2

- **SCD 1:** guarda solo el último valor.
- **SCD 2:** guarda cada versión, con `__START_AT` y `__END_AT`. La versión vigente tiene el fin vacío.

Estas 15 tablas son SCD 2. Solo un cambio en las columnas indicadas crea una versión nueva.

| Tabla | Columnas que crean una versión |
| --- | --- |
| `admision.affiliations` | Estado, activo, país, departamento, provincia y distrito |
| `agendamiento_medico.physician_schedule_blocks` | Médico, fecha, horario, turno, especialidad, consultorio, sede y activo |
| `centro_quirurgico.operating_room` | Sede y activo |
| `configuracion.branch` | Nombre, ciudad, región, país y activo |
| `configuracion.clinical_offices` | Especialidad, grupo, servicio y activo |
| `configuracion.clinical_shifts` | Inicio y fin |
| `configuracion.financing_source_rates` | Financiador, plan y activo |
| `configuracion.product_plan` | Tipo de pago, tipo de comprobante y activo |
| `configuracion.service_catalog_product_plan` | Servicio, plan, precio y activo |
| `economia.cash_register` | Sede y activo |
| `farmacia.pharmacy_product` | Stock mínimo, tipo, centro de costo, presupuesto, denominación, concentración, presentación, forma y activo |
| `farmacia.pharmacy_product_plan` | Precio unitario y activo |
| `farmacia.pharmacy_warehouse` | Sede, tipo de local y activo |
| `personal.user_clinical_specialties` | Profesional, especialidad y activo |
| `personal.user_details` | Profesión y activo |

**Para verlo con los datos inventados:** a los 45 días del inicio sube el stock mínimo de algunos productos y a los 60 sube el precio de la tomografía. La versión anterior queda guardada.

```sql
SELECT service_catalog_id, price, __START_AT, __END_AT
FROM silver.configuracion.service_catalog_product_plan
ORDER BY service_catalog_id, __START_AT;
```

Se ve una versión nueva solo si hubo una carga antes del cambio y otra después. La historia empieza en la primera carga.

## Calidad

Las reglas están en `<módulo>/reglas.sql`. Hay dos tipos:

| Tipo | Qué pasa con la fila |
| --- | --- |
| `reject` | No se publica. Va a la cuarentena con su motivo |
| `warn` | Se publica, con la regla anotada en la columna `advertencias` |

| Regla | Tipo | Qué comprueba |
| --- | --- | --- |
| `ojo_valido` | reject | El ojo es un código conocido (exámenes, diagnósticos, procedimientos, refracción, cirugías) |
| `tamano_archivo_positivo` | reject | El archivo no está vacío |
| `cantidad_receta_positiva` | reject | La receta pide al menos una unidad |
| `cantidad_dispensada_no_negativa` | reject | Lo entregado no es negativo |
| `estado_cirugia_valido` | reject | El estado existe |
| `orden_horas_cirugia` | reject | La cirugía no termina antes de empezar |
| `horario_invertido` | warn | El fin no es anterior al inicio |
| `atencion_sin_marca_triaje` | warn | Una atención completada tiene triaje |
| `triaje_posterior_atencion`, `refraccion_posterior_atencion` | warn | El paso previo no se registró después |
| `cantidad_dispensada_supera_receta` | warn | No se entregó más de lo recetado |
| `importe_cuota_negativo`, `stock_negativo` | warn | El valor no es negativo |
| `cantidad_venta_no_positiva`, `cantidad_preventa_no_positiva` | warn | Hay al menos una unidad |
| `importe_linea_venta`, `importe_linea_preventa` | warn | Cantidad, precio y total cuadran |

Además, toda tabla comprueba lo técnico: clave presente y sin repetir en el lote, tipos válidos, campos requeridos, referencias válidas y lote completo.

### Cuarentena

`silver.configuracion.cuarentena` guarda una fila por rechazo.

| Columna | Contenido |
| --- | --- |
| `modulo`, `tabla`, `clave` | Qué fila es |
| `motivos` | Por qué se rechazó |
| `ingest_run_id`, `snapshot_at`, `_source_file` | De qué lote y archivo vino |
| `filas_esperadas`, `filas_recibidas`, `ocurrencias` | Conteos para revisar |

```sql
SELECT modulo, tabla, motivos, count(*) AS filas
FROM silver.configuracion.cuarentena
GROUP BY ALL
ORDER BY filas DESC;
```

### Qué pasa con el resto de la tabla

- **Tablas `delta`:** se aparta solo la fila con error. Las demás se publican.
- **Tablas `full`:** la foto debe llegar completa y sin rechazos. Si una fila falla, la tabla **conserva su última foto válida**. Si nunca tuvo una, queda vacía. Así nunca mezcla fotos distintas.

Los datos inventados traen errores a propósito para ver todo esto. [Lista de errores](specs/datos-inventados.md)

## Zona horaria

Las horas se guardan en UTC. El día operativo se calcula con `America/Lima`.

## Archivos de cada módulo

| Archivo | Contenido |
| --- | --- |
| `contract.json` | Tablas, claves, tipos y obligatoriedad. Admisión no lo usa: su SQL se mantiene a mano |
| `reglas.sql` | Las reglas `reject` y `warn` |
| `sql/` | El SQL del pipeline y de las tablas por lotes |
| `publicacion.json` | Qué tablas publica el job y de qué dependen |
| `resources/` | El job y el pipeline |

El SQL que sale de un contrato no se edita a mano. Para cambiarlo, desde la raíz:

```powershell
python -B lakehouse/transformations/silver/_tools/sincronizar_contratos.py
python -B lakehouse/transformations/silver/_tools/generate.py
```

El primero alinea los contratos con el esquema de origen. El segundo genera el SQL con [`plantillas.sql`](../lakehouse/transformations/silver/_tools/plantillas.sql) y [`plantillas.yml`](../lakehouse/transformations/silver/_tools/plantillas.yml).

## Ejecutar un solo módulo

```powershell
databricks bundle run publicar_farmacia -p <perfil>
```
