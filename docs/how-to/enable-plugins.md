# How to test Kafka, PostgreSQL (JDBC), or RabbitMQ (AMQP) alongside HTTP

If your performance suite needs to publish to Kafka, query PostgreSQL, or publish to RabbitMQ in addition to HTTP requests, enable the corresponding plugin overlay when rendering the template.

## Enable one or more plugins at render time

Pass `<Plugin>PluginEnabled=true` for each protocol you need. You can combine multiple plugins in a single project:

```bash
galaxio template init gatling/scala-sbt \
  --set KafkaPluginEnabled=true \
  --set JdbcPluginEnabled=true \
  --set AmqpPluginEnabled=true \
  --set Name=my-service \
  --set NameWord=myservice \
  -d ./perf-tests
```

If you need non-default broker or database settings baked into `simulation.conf`, set them in the same command:

- **Kafka:** `--set KafkaUrl=kafka.example.com:9092 --set KafkaTopic=orders.events`
- **JDBC (PostgreSQL):** `--set DbUrl=jdbc:postgresql://db.example.com:5432/orders --set DbUser=perf --set DbPassword=secret`
- **AMQP (RabbitMQ):** `--set AmqpHost=rmq.example.com --set AmqpPort=5672 --set AmqpLogin=perf --set AmqpPassword=secret --set AmqpQueue=orders_queue`

To avoid storing real credentials in version control, keep local defaults at render time and supply target endpoints via `-D` flags when running simulations (for example `-DdbUrl=... -DdbUser=... -DdbPassword=...`).

## Add Schema Registry Avro support to a Kafka project

If your Kafka messages use Confluent Schema Registry Avro, the Kafka overlay already includes the `https://packages.confluent.io/maven/` repository in the generated build file. Add `io.confluent:kafka-avro-serializer` and `io.confluent:kafka-streams-avro-serde` to your generated `Dependencies.scala`, `pom.xml`, `build.gradle`, or `build.gradle.kts`, excluding `org.apache.kafka:kafka-clients` so it does not conflict with the plugin's dependency.

If you pin `KafkaPluginVersion` below `1.3.0`, keep the `packages.confluent.io` repository enabled because those versions depend on Confluent-hosted artifacts.

## Tune JDBC and AMQP timeouts for production runs

Generated projects set conservative starter defaults (`connectionTimeout` of 10 seconds for JDBC, `replyTimeout` of 10 seconds and `consumerThreadsCount` of `1` for AMQP) so missing local infrastructure fails quickly.

Before running sustained load against a real broker or database, adjust these settings in the generated protocol builder file:

- **Scala (`scala-sbt`, `scala-gradle`):** `src/<test|gatling>/scala/<PackagePath>/<NameWord>/<NameWord>.scala`
- **Java (`java-maven`, `java-gradle`):** `src/<test|gatling>/java/<PackagePath>/<NameWord>/Performance.java`
- **Kotlin (`kotlin-maven`, `kotlin-gradle`):** `src/<test|gatling>/kotlin/<PackagePath>/<NameWord>/Performance.kt`

For all plugin inputs, defaults, and overlay file paths, see the [Template Inputs and Syntax Reference](../reference/inputs.md) and [Templates and Pack Reference](../reference/templates.md). For why starter timeouts and the Confluent repository behave this way, see [Design Decisions and Invariants](../explanation/design-decisions.md).
