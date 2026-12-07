# Documentación de SGH

Empieza por [Desplegar](desplegar.md) si quieres probar el proyecto, o por [Arquitectura](01-arquitectura.md) si quieres entenderlo.

## Guías

| Documento | Para qué sirve |
| --- | --- |
| [Desplegar](desplegar.md) | Ponerlo en marcha en tu cuenta, paso a paso |
| [01 · Arquitectura](01-arquitectura.md) | Las piezas y cómo se conectan |
| [02 · Bronze](02-bronze.md) | Cómo entran los datos |
| [03 · Silver](03-silver.md) | Cómo se limpian y cómo se guarda su historia |
| [04 · Gold](04-gold.md) | Las tablas y las métricas de negocio |
| [Extra · Modelos predictivos](extra-modelos-predictivos.md) | Cómo se eligen los pronósticos |

## Especificaciones

Cada una dice qué hace una parte, qué entra y qué sale, sus reglas y cómo se comprueba.

| Especificación | Tema |
| --- | --- |
| [Datos inventados](specs/datos-inventados.md) | Los datos de la clínica ficticia |
| [Ingesta](specs/ingesta.md) | Del origen a Bronze |
| [Calidad en Silver](specs/silver-calidad.md) | Reglas, cuarentena e historia |
| [Gold](specs/gold.md) | Hechos, dimensiones y métricas |
| [Gobierno](specs/gobierno.md) | Roles, máscaras y permisos |
| [Eventos](specs/eventos.md) | Citas y atenciones como eventos |
| [Pronósticos](specs/pronosticos.md) | Torneo de modelos |
| [Asistente](specs/asistente.md) | Preguntas del personal, con fuentes |
| [Consumo y Genie](specs/consumo-y-genie.md) | Dashboards y preguntas en español |
| [Despliegue](specs/despliegue.md) | El comando, el candado y GitHub Actions |

## Junto al código

- [Bronze](../lakehouse/transformations/bronze/README.md) · [Gold](../lakehouse/transformations/gold/README.md) · [Eventos](../lakehouse/transformations/eventos/README.md)
- [Gobierno](../lakehouse/gobierno/README.md) · [Pronósticos](../lakehouse/predicciones/README.md) · [Asistente](../lakehouse/asistente/README.md) · [Orquestación](../lakehouse/orquestacion/README.md)
- [Consumo](../consumo/README.md) · [Benchmark de Genie](../consumo/genie_benchmark.md)
