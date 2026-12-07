-- ¿Este correo puede usar el asistente?
SELECT count(*) > 0 AS puede FROM gold.asistente.acceso WHERE usuario = lower(:correo);
