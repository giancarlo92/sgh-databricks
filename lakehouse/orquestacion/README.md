# SGH · Orquestación

Un solo job, **SGH - Carga completa**, carga todo en orden. Es manual: no tiene horario.

## Pasos

Son 21 tareas en serie. En las cuentas propias son 22: al final corre también el asistente.

| Paso | Tareas | Qué ejecuta |
| --- | ---: | --- |
| Bronze | 8 | Los jobs `SGH - Ingesta bronze.<módulo>` |
| Silver | 8 | Los jobs `SGH - Publicar silver.<módulo>` |
| Eventos | 1 | El pipeline `SGH - eventos` |
| Seguridad | 1 | El job `SGH - Seguridad`. Va antes de Gold, que usa sus funciones |
| Gold | 1 | El pipeline `SGH - gold` |
| Pronósticos | 1 | El job `SGH - Pronósticos` |
| Motivos | 1 | El job `SGH - Motivos de consulta` |
| Asistente | 1 | Solo en las cuentas propias: el job [`SGH - Asistente`](../asistente/README.md), que pone al día sus textos y buscadores |

Los módulos van en este orden: configuración, personal, admisión, agendamiento médico, atenciones, centro quirúrgico, economía y farmacia.

## Qué no incluye

| Job | Cuándo se ejecuta |
| --- | --- |
| `SGH - Métricas gold` | Después de la primera carga y cuando cambia una métrica |
| `SGH - Verificación gold` | Cuando quieras comprobar Gold |
| `SGH - Simulador de eventos` | Cuando quieras enviar eventos |

## Reglas

- **En serie**, porque Free Edition ejecuta un job a la vez.
- Si una tarea falla, las siguientes no corren. Corrige y vuelve a ejecutar.
- Repetirlo es seguro: un lote ya cargado no se duplica.
- Cada job se puede ejecutar también por separado.
- Al terminar, actualiza los dashboards: guardan resultados.

## Ejecutar

En Databricks: *Jobs & Pipelines* → *SGH - Carga completa* → *Run now*. O desde la raíz:

```powershell
databricks bundle run carga_completa -p <perfil>
```

Definición: [`resources/`](resources). Guía completa: [Desplegar](../../docs/desplegar.md).
