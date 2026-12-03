-- Avance de un envío, para el panel, mientras el pipeline SGH - eventos escucha en modo continuo.
-- mensajes: los que el pipeline guardó en Bronze desde :desde (hora UTC en que empezó el envío); con esto el panel
--           sabe cuándo entró todo lo enviado.
-- eventos:  los que hay en Silver (sin repetidos); llegan unos segundos después de Bronze y son lo que lee el tablero.
-- citas:    las que muestra el tablero Eventos en vivo (Gold).
SELECT (SELECT COUNT(*) FROM bronze.eventos.mensajes WHERE ingerido_at >= CAST(:desde AS TIMESTAMP)) AS mensajes,
       (SELECT COUNT(*) FROM silver.eventos.eventos_cita) + (SELECT COUNT(*) FROM silver.eventos.eventos_atencion) AS eventos,
       (SELECT COUNT(*) FROM gold.eventos.recorrido_citas) AS citas
