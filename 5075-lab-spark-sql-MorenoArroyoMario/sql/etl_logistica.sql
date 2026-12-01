-- ==============================================================================
-- FASE 1: Pipeline Batch 100% Spark SQL
-- Fichero: sql/etl_logistica.sql
-- ==============================================================================

-- 1. Vista temporal sobre el fichero CSV en HDFS (Capa Bronce)
CREATE OR REPLACE TEMPORARY VIEW telemetria_raw
USING csv
OPTIONS (
  path 'hdfs://namenode:9000/datos/raw/telemetria_envios.csv',
  header 'true',
  inferSchema 'true'
);

-- 2. Materialización de tabla analítica en Parquet particionado (Capa Plata/Oro)
DROP TABLE IF EXISTS resumen_rutas;

CREATE TABLE resumen_rutas
USING parquet
PARTITIONED BY (zona)
LOCATION 'hdfs://namenode:9000/datos/curated/resumen_rutas/'
AS
SELECT
  id_ruta,
  COUNT(*) AS total_envios,
  ROUND(AVG(retraso_min), 2) AS retraso_medio_min,
  ROUND(AVG(temperatura_c), 2) AS temp_media_c,
  zona
FROM telemetria_raw
WHERE temperatura_c IS NOT NULL
  AND retraso_min >= 0
GROUP BY id_ruta, zona;

-- 3. Auditoría del plan de ejecución con Catalyst (Evidencia E2)
EXPLAIN EXTENDED
SELECT
  id_ruta,
  COUNT(*) AS total_envios,
  ROUND(AVG(retraso_min), 2) AS retraso_medio_min,
  ROUND(AVG(temperatura_c), 2) AS temp_media_c,
  zona
FROM telemetria_raw
WHERE temperatura_c IS NOT NULL
  AND retraso_min >= 0
GROUP BY id_ruta, zona;

-- 4. Consulta de comprobación sobre la tabla materializada
SELECT * FROM resumen_rutas ORDER BY zona, id_ruta;