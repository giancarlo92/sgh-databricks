-- La app usa su propio usuario. Solo puede leer gold.asistente: no ve pacientes ni puede cambiar datos.
--   Se corre una vez, después de crear la app. :app es su identificador (service_principal_client_id).
EXECUTE IMMEDIATE concat('GRANT USE CATALOG ON CATALOG gold TO `', :app, '`');
EXECUTE IMMEDIATE concat('GRANT USE SCHEMA, SELECT ON SCHEMA gold.asistente TO `', :app, '`');

-- Existencias y movimientos salen de tablas con filtro de montos (gold.seguridad.filtro_montos): sin rol, la app no ve ninguna fila.
-- caja_farmacia ve montos pero no datos clínicos; igual la app solo puede leer gold.asistente.
MERGE INTO gold.seguridad.usuarios AS u
USING (SELECT :app AS usuario) AS a
ON lower(u.usuario) = lower(a.usuario)
WHEN NOT MATCHED THEN INSERT (usuario, rol, nota) VALUES (a.usuario, 'caja_farmacia', 'Asistente: lee precios, existencias y movimientos');
