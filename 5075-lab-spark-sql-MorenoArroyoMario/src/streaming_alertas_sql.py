from pyspark.sql import SparkSession

def main():
    spark = (
        SparkSession.builder
        .appName("AlertasTermicasStreamingSQL")
        .getOrCreate()
    )
    spark.sparkContext.setLogLevel("WARN")

    # 1. Lectura continua desde Kafka (broker interno en docker-compose)
    df_kafka = (
        spark.readStream
        .format("kafka")
        .option("kafka.bootstrap.servers", "kafka:29092")
        .option("subscribe", "telemetria-sensores")
        .option("startingOffsets", "latest")
        .load()
    )

    # 2. Registro de vista temporal para delegar toda la lógica a Spark SQL
    df_kafka.createOrReplaceTempView("kafka_raw")

    # 3. Parseo JSON y filtrado de alertas críticas (> 8.0 °C) 100% en SQL
    df_alertas = spark.sql("""
        SELECT
            datos.id_envio,
            datos.id_ruta,
            datos.temperatura_c,
            datos.marca_tiempo
        FROM (
            SELECT from_json(
                CAST(value AS STRING),
                'id_envio STRING, id_ruta STRING, temperatura_c DOUBLE, marca_tiempo TIMESTAMP'
            ) AS datos
            FROM kafka_raw
        )
        WHERE datos.temperatura_c IS NOT NULL
          AND datos.temperatura_c > 8.0
    """)

    # 4. Persistencia en HDFS (Parquet) con tolerancia a fallos (checkpointing)
    query = (
        df_alertas.writeStream
        .outputMode("append")
        .format("parquet")
        .option("path", "hdfs://namenode:9000/datos/alertas_termicas/")
        .option("checkpointLocation", "hdfs://namenode:9000/checkpoints/alertas_termicas/")
        .trigger(processingTime="10 seconds")
        .start()
    )

    query.awaitTermination()

if __name__ == "__main__":
    main()