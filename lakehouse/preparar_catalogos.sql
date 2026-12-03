-- Preparar Unity Catalog con el almacenamiento administrado del workspace.
BEGIN
  CREATE CATALOG IF NOT EXISTS bronze COMMENT 'SGH Databricks - Bronze';
  CREATE CATALOG IF NOT EXISTS silver COMMENT 'SGH Databricks - Silver';
  CREATE CATALOG IF NOT EXISTS gold COMMENT 'SGH Databricks - Gold';

  CREATE SCHEMA IF NOT EXISTS bronze.admision COMMENT 'SGH Databricks - Admision';
  CREATE SCHEMA IF NOT EXISTS bronze.agendamiento_medico COMMENT 'SGH Databricks - Agendamiento medico';
  CREATE SCHEMA IF NOT EXISTS bronze.economia COMMENT 'SGH Databricks - Economia';
  CREATE SCHEMA IF NOT EXISTS bronze.atenciones COMMENT 'SGH Databricks - Atenciones';
  CREATE SCHEMA IF NOT EXISTS bronze.centro_quirurgico COMMENT 'SGH Databricks - Centro quirurgico';
  CREATE SCHEMA IF NOT EXISTS bronze.farmacia COMMENT 'SGH Databricks - Farmacia';
  CREATE SCHEMA IF NOT EXISTS bronze.personal COMMENT 'SGH Databricks - Personal';
  CREATE SCHEMA IF NOT EXISTS bronze.configuracion COMMENT 'SGH Databricks - Configuracion';
  CREATE SCHEMA IF NOT EXISTS bronze.eventos COMMENT 'SGH Databricks - Eventos';

  CREATE SCHEMA IF NOT EXISTS silver.admision COMMENT 'SGH Databricks - Admision';
  CREATE SCHEMA IF NOT EXISTS silver.agendamiento_medico COMMENT 'SGH Databricks - Agendamiento medico';
  CREATE SCHEMA IF NOT EXISTS silver.economia COMMENT 'SGH Databricks - Economia';
  CREATE SCHEMA IF NOT EXISTS silver.atenciones COMMENT 'SGH Databricks - Atenciones';
  CREATE SCHEMA IF NOT EXISTS silver.centro_quirurgico COMMENT 'SGH Databricks - Centro quirurgico';
  CREATE SCHEMA IF NOT EXISTS silver.farmacia COMMENT 'SGH Databricks - Farmacia';
  CREATE SCHEMA IF NOT EXISTS silver.personal COMMENT 'SGH Databricks - Personal';
  CREATE SCHEMA IF NOT EXISTS silver.configuracion COMMENT 'SGH Databricks - Configuracion';
  CREATE SCHEMA IF NOT EXISTS silver.eventos COMMENT 'SGH Databricks - Eventos';

  CREATE SCHEMA IF NOT EXISTS gold.admision COMMENT 'SGH Databricks - Admision';
  CREATE SCHEMA IF NOT EXISTS gold.agendamiento_medico COMMENT 'SGH Databricks - Agendamiento medico';
  CREATE SCHEMA IF NOT EXISTS gold.economia COMMENT 'SGH Databricks - Economia';
  CREATE SCHEMA IF NOT EXISTS gold.atenciones COMMENT 'SGH Databricks - Atenciones';
  CREATE SCHEMA IF NOT EXISTS gold.centro_quirurgico COMMENT 'SGH Databricks - Centro quirurgico';
  CREATE SCHEMA IF NOT EXISTS gold.farmacia COMMENT 'SGH Databricks - Farmacia';
  CREATE SCHEMA IF NOT EXISTS gold.personal COMMENT 'SGH Databricks - Personal';
  CREATE SCHEMA IF NOT EXISTS gold.configuracion COMMENT 'SGH Databricks - Configuracion';
  CREATE SCHEMA IF NOT EXISTS gold.eventos COMMENT 'SGH Databricks - Eventos';

END;
