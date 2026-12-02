# Pipeline Unificado de Datos con Spark SQL (ETL Batch en HDFS y Alertas en Streaming desde Apache Kafka)

**Autor:** Mario Moreno Arroyo  
**Módulo:** Sistemas de Big Data (IABD) — Laboratorio AEE  
**Tecnologías:** Apache Spark 3.5.3 · Apache Hadoop HDFS · Apache Kafka (KRaft) · Docker Compose  

---

## 1. Contexto y Arquitectura de la Solución

Este proyecto despliega una plataforma de procesamiento distribuido sobre **Apache Spark 3.5.3** para una operadora logística especializada en distribución farmacéutica a temperatura controlada (cadena de frío). El objetivo es resolver dos cargas de trabajo críticas sobre un único motor de ejecución y un mismo lenguaje declarativo (**Spark SQL**), evitando duplicar la lógica de negocio:

1. **Capa Batch (`sql/etl_logistica.sql`):** Depuración de registros históricos diarios en formato CSV depositados en HDFS, limpieza de valores nulos y anomalías (`temperatura_c IS NULL` o `retraso_min < 0`), cálculo de KPIs operativos por ruta y zona, y materialización en formato columnar **Parquet** particionado por `zona`.
2. **Capa Streaming (`src/streaming_alertas_sql.py`):** Ingesta continua en tiempo casi real desde un *topic* de **Apache Kafka**, delegando el parseo JSON (`from_json`) y el filtrado de roturas térmicas críticas (`temperatura_c > 8.0`) íntegramente a `spark.sql()`, con persistencia en HDFS y tolerancia a fallos garantizada mediante *checkpointing*.

### Estructura del Repositorio

```text
5075-lab-spark-sql-MorenoArroyoMario/
├── .gitignore                      # Exclusión de logs, metastore_db/, spark-warehouse/, checkpoints y caché
├── README.md                       # Guía reproducible de despliegue, ejecución y conclusiones técnicas
├── docker-compose.yml              # Orquestación del clúster (HDFS, Kafka KRaft, Spark Master/Worker)
├── sql/
│   └── etl_logistica.sql           # Pipeline ETL Batch 100% Spark SQL (Fase 1)
├── src/
│   └── streaming_alertas_sql.py    # Pipeline Structured Streaming híbrido Kafka + spark.sql() (Fase 2)
└── docs/
    └── informe_evidencias.pdf      # Memoria técnica con evidencias E1–E5 comentadas y citas IEEE

