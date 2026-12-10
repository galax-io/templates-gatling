# How to test Kafka, PostgreSQL (JDBC), or RabbitMQ (AMQP) alongside HTTP

## Enable one or more plugins at render time

Pass `<Plugin>PluginEnabled=true` for each protocol overlay you need (all three can be combined in one project):

```bash
galaxio template init gatling/scala-sbt \
  --set KafkaPluginEnabled=true \
  --set JdbcPluginEnabled=true \
  --set AmqpPluginEnabled=true \
  --set Name=my-service \
  --set NameWord=myservice \
  -d ./perf-tests
```

Optionally set target broker/database endpoints at render time:

- **Kafka:** `--set KafkaUrl=kafka.example.com:9092 --set KafkaTopic=orders.events`
- **JDBC (PostgreSQL):** `--set DbUrl=jdbc:postgresql://db.example.com:5432/orders --set DbUser=perf --set DbPassword=secret`
- **AMQP (RabbitMQ):** `--set AmqpHost=rmq.example.com --set AmqpPort=5672 --set AmqpLogin=perf --set AmqpPassword=secret --set AmqpQueue=orders_queue`

To keep real credentials out of Git, render with local defaults and pass target endpoints via `-D` flags at run time (for example `-DdbUrl=... -DdbUser=... -DdbPassword=...`). See [Optional plugin inputs](../reference/inputs.md#optional-plugin-connection-inputs) for defaults.

## Add Schema Registry Avro support to Kafka

The Kafka overlay declares `https://packages.confluent.io/maven/` in the generated build file. Add `io.confluent:kafka-avro-serializer` and `io.confluent:kafka-streams-avro-serde` to `Dependencies.scala`, `pom.xml`, `build.gradle`, or `build.gradle.kts`, excluding `org.apache.kafka:kafka-clients` so it does not conflict with the plugin's dependency.

If you pin `KafkaPluginVersion` below `1.3.0`, keep the `packages.confluent.io` repository enabled because those releases depend on Confluent-hosted artifacts.

## Tune JDBC and AMQP timeouts for sustained load

Starter configurations set short timeouts (`connectionTimeout` = 10 seconds for JDBC; `replyTimeout` = 10 seconds and `consumerThreadsCount` = `1` for AMQP) so missing local services fail fast. Before sustained load runs, tune these values in the protocol builder file:

- **Scala (`scala-sbt`, `scala-gradle`):** `src/<test|gatling>/scala/<PackagePath>/<NameWord>/<NameWord>.scala`
- **Java (`java-maven`, `java-gradle`):** `src/<test|gatling>/java/<PackagePath>/<NameWord>/Performance.java`
- **Kotlin (`kotlin-maven`, `kotlin-gradle`):** `src/<test|gatling>/kotlin/<PackagePath>/<NameWord>/Performance.kt`
