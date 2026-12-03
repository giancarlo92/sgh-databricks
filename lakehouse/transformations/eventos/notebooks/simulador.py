# Databricks notebook source
# MAGIC %md
# MAGIC # SGH · Simulador de eventos
# MAGIC
# MAGIC Reproduce como mensajes de Kafka o Event Hubs lo que pasó con las citas de Gold, sin tocar la fuente
# MAGIC de datos. Cada hito (reserva, llegada, triaje, refracción, consulta, cancelación, ausencia) sale con su hora
# MAGIC real y con los números reales de cita, paciente, atención y encuentro, así que se cruza con el resto de Gold.
# MAGIC
# MAGIC Envía `eventos_por_ciclo` hitos cada `intervalo_segundos` durante `duracion_minutos`: 10 cada 60 s durante
# MAGIC 2 min son 2 envíos de 10. Tras cada envío espera a que termine su intervalo antes de mandar el siguiente, así
# MAGIC que dura siempre los minutos pedidos. Los hitos son los de las citas con fecha entre `desde` y `hasta`
# MAGIC (vacíos = todas), en el orden en que ocurrieron; si se acaban, los envíos que faltan van vacíos. Cada envío es
# MAGIC un archivo por tópico en el volumen `bronze.eventos.kafka`. Como en Kafka, una pequeña parte de los mensajes llega
# MAGIC repetida o atrasada: Silver los limpia. Volver a reproducir un rango no duplica nada: cada hito tiene siempre
# MAGIC el mismo `event_id`.
# MAGIC
# MAGIC Python es necesario aquí porque el simulador espera entre ciclos y escribe archivos. Su consulta está en
# MAGIC `sql/citas.sql`.

# COMMAND ----------

import json
import random
import time
import uuid
from collections import deque
from datetime import datetime, timezone
from pathlib import Path

dbutils.widgets.text("desde", "")
dbutils.widgets.text("hasta", "")
dbutils.widgets.text("solo_nuevos", "false")  # true: solo los hitos que aún no están en Silver
dbutils.widgets.text("intervalo_segundos", "30")
dbutils.widgets.text("eventos_por_ciclo", "100")
dbutils.widgets.text("duracion_minutos", "2")
dbutils.widgets.text("duplicados_pct", "2")
dbutils.widgets.text("atrasados_pct", "3")
dbutils.widgets.text("sql_dir", "")
dbutils.widgets.text("destino", "/Volumes/bronze/eventos/kafka")

MAX_POR_SEGUNDO = 500  # tope de hitos por segundo de intervalo: con 1 s, 500 por envío; con 30 s, 15.000
INTERVALO = max(1, int(dbutils.widgets.get("intervalo_segundos")))
EVENTOS_POR_CICLO = max(1, min(int(dbutils.widgets.get("eventos_por_ciclo")), MAX_POR_SEGUNDO * INTERVALO))
CICLOS = max(1, int(float(dbutils.widgets.get("duracion_minutos")) * 60 // INTERVALO))  # 2 min cada 30 s = 4
DUPLICADOS = float(dbutils.widgets.get("duplicados_pct")) / 100
ATRASADOS = float(dbutils.widgets.get("atrasados_pct")) / 100
DESTINO = Path(dbutils.widgets.get("destino"))
PARTICIONES = 3
PRODUCTOR = "sgh_simulador"
ESPACIO = uuid.UUID("5b6f0f8e-3c1a-4d7e-9a52-6c0d1e2f3a4b")  # para que cada hito tenga siempre el mismo event_id

# COMMAND ----------

# MAGIC %md
# MAGIC ## Hitos reales

# COMMAND ----------

spark.conf.set("spark.sql.session.timeZone", "UTC")  # las horas viajan en UTC, como en el resto del proyecto
consulta = (Path(dbutils.widgets.get("sql_dir")) / "citas.sql").read_text(encoding="utf-8")
hitos = deque(spark.sql(consulta, args={"desde": dbutils.widgets.get("desde"),
                                        "hasta": dbutils.widgets.get("hasta"),
                                        "solo_nuevos": dbutils.widgets.get("solo_nuevos")}).collect())
if not hitos:
    raise RuntimeError("Gold no tiene citas en ese rango de fechas.")
print(f"{len(hitos)} hitos en el rango, del {hitos[0].momento:%d/%m/%Y} al {hitos[-1].momento:%d/%m/%Y} · "
      f"{CICLOS} envíos de {EVENTOS_POR_CICLO} cada {INTERVALO} s durante {CICLOS * INTERVALO / 60:.1f} min")

# COMMAND ----------

# MAGIC %md
# MAGIC ## Envío

# COMMAND ----------


def mensaje(hito, offsets, enviado):
    """Mensaje con la forma de Kafka: el evento va como texto JSON en value y la clave es la cita."""
    evento = {"event_id": str(uuid.uuid5(ESPACIO, f"{hito.cita_id}:{hito.tipo}")), "event_type": hito.tipo,
              "occurred_at": hito.momento.isoformat(), "sequence_number": hito.secuencia, "schema_version": 2,
              "producer": PRODUCTOR, "correlation_id": f"cita-{hito.cita_id}", "appointment_id": hito.cita_id,
              "patient_id": hito.afiliacion_id, "sede": hito.sede, "especialidad": hito.especialidad,
              "profesional_id": hito.profesional_id}
    if hito.topico == "sgh.citas.eventos":
        evento["scheduled_for"] = hito.inicio_programado.isoformat() if hito.inicio_programado else None
    else:
        evento |= {"clinical_attention_id": hito.atencion_id, "encounter_id": hito.encuentro_id}
    particion = hito.cita_id % PARTICIONES  # misma cita, misma partición
    clave = (hito.topico, particion)
    offsets[clave] = offsets.get(clave, int(enviado.timestamp() * 1000)) + 1
    return {"topic": hito.topico, "partition": particion, "offset": offsets[clave],
            "key": evento["correlation_id"], "timestamp": enviado.isoformat(), "value": json.dumps(evento)}


retenidos, offsets, enviados_total, tiempos = [], {}, 0, []
corrida = datetime.now(timezone.utc).strftime("%Y%m%d-%H%M%S")
comienzo = time.monotonic()
for ciclo in range(1, CICLOS + 1):
    inicio = time.monotonic()
    ahora = datetime.now(timezone.utc)
    turno = [hitos.popleft() for _ in range(min(EVENTOS_POR_CICLO, len(hitos)))]
    ultimo = ciclo == CICLOS or not hitos
    lote, retenidos = retenidos, []
    for hito in turno:
        m = mensaje(hito, offsets, ahora)
        if not ultimo and random.random() < ATRASADOS:
            retenidos.append(m)  # llega en el ciclo siguiente
            continue
        lote.append(m)
        if random.random() < DUPLICADOS:  # Kafka entrega al menos una vez: el mismo evento con otro offset
            clave = (m["topic"], m["partition"])
            offsets[clave] += 1
            lote.append({**m, "offset": offsets[clave]})
    for topico in ("sgh.citas.eventos", "sgh.atencion.eventos"):
        mensajes = [m for m in lote if m["topic"] == topico]
        if mensajes:
            carpeta = DESTINO / topico
            carpeta.mkdir(parents=True, exist_ok=True)
            (carpeta / f"{corrida}-{ciclo:04d}.json").write_text(
                "\n".join(json.dumps(m) for m in mensajes) + "\n", encoding="utf-8")
    enviados_total += len(lote)
    tiempos.append(time.monotonic() - inicio)
    hasta_dia = f" · reproducido hasta el {turno[-1].momento:%d/%m/%Y %H:%M}" if turno else ""
    print(f"Envío {ciclo}/{CICLOS}: {len(lote)} mensajes{hasta_dia} · quedan {len(hitos)} hitos en el rango")
    # Espera a que termine el intervalo de este envío antes de mandar el siguiente (también tras el último).
    time.sleep(max(0, comienzo + ciclo * INTERVALO - time.monotonic()))

# El primer envío es más lento porque el volumen "despierta"; los siguientes muestran el ritmo real.
resumen = {"mensajes": enviados_total, "envios": CICLOS, "minutos": round((time.monotonic() - comienzo) / 60, 2),
           "primer_envio_s": round(tiempos[0], 2), "envio_tipico_s": round(sorted(tiempos)[len(tiempos) // 2], 2),
           "envio_mas_lento_despues_s": round(max(tiempos[1:], default=0), 2), "hitos_sin_enviar": len(hitos)}
print("Listo:", resumen, "· Ejecuta el pipeline SGH - eventos para procesarlos.")
dbutils.notebook.exit(json.dumps(resumen))
