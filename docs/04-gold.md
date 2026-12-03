# 04 · Gold

Gold tiene las tablas listas para responder preguntas de negocio. Un pipeline SQL, `SGH - gold`, calcula 31 vistas materializadas y una vista de eventos a partir de Silver. Encima hay 14 vistas métricas con 64 medidas. [Código](../lakehouse/transformations/gold/README.md)

**Grano** significa qué representa cada fila. Es lo primero que hay que mirar antes de sumar.

## Tablas y grano

| Esquema | Tabla | Una fila por |
| --- | --- | --- |
| `admision` | `fact_altas_afiliacion` | Paciente dado de alta |
| | `afiliaciones_corte` | Fecha de corte y zona |
| | `dim_paciente` | Paciente vigente |
| `agendamiento_medico` | `fact_citas` | Cita |
| | `capacidad_medica` | Bloque de agenda y cupo |
| | `asistencia_citas` | Cita, con su resultado y fecha de cierre |
| | `features_asistencia_paciente` | Paciente y fecha de corte (feature table) |
| `atenciones` | `flujo_atenciones` | Entrada de la bandeja de atención |
| | `fact_actividad_clinica` | Diagnóstico, procedimiento o línea de receta |
| | `participacion_encuentro` | Encuentro y profesional |
| | `motivos_consulta` | Anamnesis con motivo escrito (la llena un job aparte) |
| `centro_quirurgico` | `cirugias_programadas` | Programación |
| | `cirugias_realizadas` | Parte quirúrgico |
| | `suspensiones` | Suspensión |
| `economia` | `fact_movimientos_caja` | Cobro, anulación, ingreso, egreso o nota de crédito |
| | `cuotas_corte` | Cuota y fecha de corte |
| | `dim_comprobante` | Comprobante, con su comprador |
| | `conceptos_caja` | Línea activa de ingreso o egreso |
| `farmacia` | `fact_venta_farmacia` | Venta |
| | `fact_venta_linea` | Línea de venta |
| | `fact_kardex` | Línea de movimiento y almacén afectado |
| | `stock_corte` | Almacén, producto, nivel de detalle y corte |
| | `contratos_montura` | Contrato |
| | `dim_producto`, `dim_almacen` | Producto · almacén |
| `personal` | `dim_profesional` | Integrante del personal |
| | `asignacion_especialidad` | Profesional y especialidad |
| `configuracion` | `dim_fecha` | Día |
| | `dim_sede`, `dim_consultorio`, `dim_servicio` | Sede · consultorio · servicio |
| | `arancel_vigente` | Servicio, plan y vigencia |
| `eventos` | `recorrido_citas` (vista) | Cita que llegó por eventos |

`gold.predicciones` guarda los [pronósticos](../lakehouse/predicciones/README.md) y `gold.seguridad`, los [roles](../lakehouse/gobierno/README.md).

## Vistas métricas

Una vista métrica guarda la fórmula oficial de cada indicador. Así todos calculan igual. Se consultan con `MEASURE()`.

| Vista | Medidas | Qué mide |
| --- | ---: | --- |
| `admision.metricas_altas_afiliacion` | 1 | Pacientes nuevos |
| `agendamiento_medico.metricas_citas` | 9 | Citadas, atendidas, canceladas, ausentes, reprogramadas y sus tasas |
| `agendamiento_medico.metricas_capacidad_medica` | 5 | Cupos y ocupación |
| `atenciones.metricas_flujo_atenciones` | 9 | Atenciones completadas y tiempos entre pasos |
| `atenciones.metricas_actividad_clinica` | 4 | Diagnósticos, procedimientos y recetas |
| `centro_quirurgico.metricas_programacion_quirurgica` | 3 | Cirugías programadas y tasa de realización |
| `centro_quirurgico.metricas_partes_quirurgicos` | 3 | Cirugías realizadas y duración |
| `economia.metricas_caja` | 8 | Recaudación, anulado, egresos y neto |
| `eventos.metricas_recorrido_citas` | 7 | Llegadas, ausencias y esperas de los eventos |
| `farmacia.kpi_ventas_farmacia` | 3 | Ventas, importe y ticket medio |
| `farmacia.kpi_lineas_venta` | 2 | Unidades e importe por producto |
| `farmacia.kpi_stock_medicamentos` | 4 | Stock, mínimos y vencimientos |
| `farmacia.kpi_contratos_montura` | 4 | Generado, pagado y saldo |
| `personal.metricas_cobertura_especialidad` | 2 | Profesionales por especialidad |

```sql
SELECT MEASURE(citadas) AS citadas, MEASURE(atendidas) AS atendidas
FROM gold.agendamiento_medico.metricas_citas;
```

Las aplica el job **SGH - Métricas gold**. Las tasas dividen dos medidas del mismo corte y salen como fracción (0,12 es 12 %).

## Reglas de cálculo

- **Fechas.** El día operativo es el de `America/Lima`. Las citas cuentan por su fecha programada.
- **Historia.** Las dimensiones SCD 2 se cruzan por el intervalo `[desde, hasta)`: vale el dato que regía en la fecha del hecho.
- **Sede de la cita.** La de la caja que cobró la cita. Si no se cobró, la del bloque de agenda, que queda en `sede_bloque_id`.
- **Sede de caja.** En los reportes se usa `sede_reporte_id`.
- **Cita atendida.** La que tiene una consulta completada (`es_atendida`).
- **Neto de caja.** Cobros válidos menos egresos activos. Lo anulado ya no está en los cobros.
- **Ventas.** Solo cuentan las completadas (`es_completada`).
- **Existencias.** El mínimo se compara por producto y el vencimiento, por lote. Siempre del último corte completo.
- **No se suman cortes.** `afiliaciones_corte`, `cuotas_corte` y `stock_corte` repiten datos por fecha: se usa una sola.

## Feature table de asistencia

`features_asistencia_paciente` guarda el historial de asistencia de cada paciente, sin ver el futuro. Sirve para estudiar las ausencias. Su llave es `PRIMARY KEY (afiliacion_id, fecha_corte TIMESERIES)`. Unity Catalog la reconoce como feature table y la columna `TIMESERIES` permite buscar «lo que se sabía ese día». [SQL](../lakehouse/transformations/gold/sql/features.sql) · [Consulta de ejemplo](../lakehouse/transformations/gold/consultas/features_asistencia_a_fecha.sql)

**Grano.** Una fila por paciente y `fecha_corte`, que es el día siguiente al cierre de una cita. La fila suma lo cerrado antes de esa fecha. Por eso una cita del día D solo ve hasta D − 1: nunca su propio resultado.

| Columna | Contenido |
| --- | --- |
| `citas_previas` | Citas no canceladas ya cerradas |
| `asistencias_previas`, `atenciones_previas`, `ausencias_previas` | Cuántas terminaron así |
| `cancelaciones_previas` | Citas canceladas ya cerradas |
| `tasa_ausencia_previa` | Ausencias entre citas previas. Vacía si no hay citas |
| `fecha_ultima_cita`, `fecha_ultima_atencion`, `fecha_ultima_ausencia` | Fechas programadas |

La consulta devuelve una fila por cita cerrada con su resultado y el historial que valía ese día. Acepta `:desde` y `:hasta`.

**Ejemplo inventado.** Un paciente falta el día 20 y vuelve el 21. La cita del 21 ya ve la ausencia del 20, pero no su propio resultado, que entra el 22.

| Cita | ¿Faltó? | Citas previas | Ausencias previas |
| --- | --- | ---: | ---: |
| Día 20 | Sí | 0 | 0 |
| Día 21 | No | 1 | 1 |
| Día 30 | No | 2 | 1 |

### Regla única de asistencia

`asistencia_citas` decide el resultado de cada cita en un solo lugar: `cancelada`, `pendiente`, `atencion`, `asistencia` o `ausencia`. La usan la feature table, el dashboard de Ausencias y los eventos.

| Concepto | Regla |
| --- | --- |
| Asistencia | Hubo triaje, refracción, consulta o un cobro con importe y sin anular de esa cita |
| Atención | La consulta se completó. También cuenta como asistencia |
| Ausencia | No se canceló, su día pasó y no hubo nada de lo anterior |
| Cierre | El día de la cita o, si el registro fue posterior, ese día |
| Corte | Solo se cierran las citas anteriores al día de la última cita creada |

**Por qué cuenta el cobro:** hay servicios que no registran triaje ni consulta aunque el paciente venga. El cobro muestra que vino. Para contar se usan `es_asistencia`, `es_atencion` y `es_ausencia`.

## Motivos de consulta con IA

El job **SGH - Motivos de consulta** lee el motivo que escribe el médico, que es texto libre, y llena `atenciones.motivos_consulta`.

| Función | Resultado |
| --- | --- |
| `ai_classify` | Una de 8 categorías: Visión borrosa, Ojo rojo o irritado, Cuerpo extraño o golpe, Dolor o cansancio visual, Enfermedad conocida, Control o chequeo, Lentes o medida, Otro |
| `ai_extract` | El ojo y desde cuándo |
| `ai_mask` | El texto sin nombres, teléfonos, correos, documentos ni direcciones |

Solo los textos nuevos llaman a la IA. Un texto repetido reutiliza su resultado. [Detalle](../lakehouse/transformations/gold/README.md#motivos-de-consulta-con-ai-functions)

## Gráficos de inicio

Nueve [consultas](../lakehouse/transformations/gold/inicio) para una pantalla de inicio. Los dashboards usan las mismas reglas.

| Gráfico | Fuente | Cálculo |
| --- | --- | --- |
| Citados y atendidos | `fact_citas` | Citas por fecha programada y cuántas se atendieron |
| Recaudación por sede | `fact_movimientos_caja` | Cobros válidos por sede y fecha operativa |
| Top 5 de atenciones por médico | `flujo_atenciones` | Atenciones completadas |
| Top 5 de atenciones por especialidad | `flujo_atenciones` | Atenciones completadas |
| Próximos vencimientos | `stock_corte` | Lotes con existencia, por días a vencer |
| Pacientes nuevos por mes | `fact_altas_afiliacion` | Altas de toda la institución |
| Cirugías programadas y realizadas | `cirugias_programadas`, `cirugias_realizadas` | Por fecha de cita y por fecha del parte |
| Productos bajo stock mínimo | `stock_corte` | Existencia frente al mínimo |
| Diagnósticos y procedimientos frecuentes | `fact_actividad_clinica` | Conteo por tipo y código |

## Reportes

Diez [consultas](../lakehouse/transformations/gold/reportes), una por reporte operativo. También son las pestañas del dashboard `SGH · Reportes`.

| Reporte | Fuente principal | Regla clave |
| --- | --- | --- |
| Arqueo de caja diario | `fact_movimientos_caja` | Detalle por cajero y totales por medio de pago, anulaciones y neto |
| Balance general por sede | `fact_movimientos_caja` | Las mismas reglas del arqueo, todos los cajeros |
| Contratos de montura | `contratos_montura` | Saldo contractual = total − adelanto − descuento |
| Citas por especialidad | `fact_citas`, `flujo_atenciones` | Agrupado por profesional |
| Kardex | `fact_kardex` | Saldo inicial, entradas, salidas y saldo acumulado |
| Ventas del día | `fact_venta_farmacia`, `fact_movimientos_caja` | Operaciones cobradas por fecha de cobranza |
| Stock de medicamentos | `stock_corte` | Último corte, por producto, con saldo positivo |
| Medicamentos próximos a vencer | `stock_corte` | Por lote. Riesgo: 0–89, 90–179 y 180 días o más |
| Historial de medicamentos | `fact_venta_farmacia`, `fact_venta_linea` | Despachos de ventas completadas de un paciente |
| Campaña catarata y pterigión | `fact_actividad_clinica` | Último diagnóstico por paciente y condición, sin los códigos de seguimiento `Z48%` y `H59%` |

## Verificación

El job **SGH - Verificación gold** ejecuta 103 pruebas, las 64 medidas y las 19 consultas de inicio y reportes. Comprueba granos, importes, relaciones con Silver y que la feature table no vea el futuro. Falla si algo da ERROR. Un aviso no lo detiene.

```powershell
databricks bundle run verificacion -p <perfil>
```
