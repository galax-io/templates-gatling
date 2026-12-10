# Template Inputs and Syntax Reference

This page lists every input declared in `*/galaxio-template.yaml`, along with template placeholder syntax and conditional overlay evaluation. All inputs have `type: string`.

## Project and package inputs (all templates)

| Input | Type | Default | Constraint / Effect |
| --- | --- | --- | --- |
| `Name` | `string` | `myservice` | Project name written to `README.md` and the build descriptor (`name` in `build.sbt`, `artifactId` in `pom.xml`, `rootProject.name` in `settings.gradle*`). |
| `NameWord` | `string` | `myservice` | Package segment and directory name under `<PackagePath>`. Must be a valid Java/Scala/Kotlin identifier (no spaces or hyphens). |
| `Package` | `string` | `org.galaxio.performance` | Base package / group ID in build descriptors and source `package` declarations. |
| `PackagePath` | `string` | `org/galaxio/performance` | Filesystem directory path matching `Package` (`Package` with `.` replaced by `/`). Must stay aligned with `Package`. |

## Framework and library version inputs (all templates)

| Input | Type | Default | Target |
| --- | --- | --- | --- |
| `GatlingVersion` | `string` | `3.13.5` | `io.gatling.highcharts:gatling-charts-highcharts` and `io.gatling:gatling-test-framework`. |
| `GatlingPicatinnyVersion` | `string` | `1.25.0` | `org.galaxio:gatling-picatinny_2.13` (Scala suffix `_2.13` across all six templates). |

## Runtime simulation and logging inputs (all templates)

These inputs populate `<resourceRoot>/simulation.conf` and can be overridden at runtime via JVM `-D<key>=<value>` system properties.

| Input | Type | Default | `simulation.conf` key |
| --- | --- | --- | --- |
| `BaseUrl` | `string` | `http://localhost` | `baseUrl` |
| `BaseAuthUrl` | `string` | `http://localhost/auth` | `baseAuthUrl` |
| `WsBaseUrl` | `string` | `ws://localhost/ws` | `wsBaseUrl` |
| `Intensity` | `string` | `60 rpm` | `intensity` |
| `StagesNumber` | `string` | `"2"` | `stagesNumber` |
| `RampDuration` | `string` | `1 second` | `rampDuration` |
| `StageDuration` | `string` | `1 second` | `stageDuration` |
| `TestDuration` | `string` | `5 seconds` | `testDuration` |
| `Pacing` | `string` | `1 second` | `pacing` |
| `ScenarioName` | `string` | `Synthetic business flow` | `scenarioName` |
| `StartupBannerEnabled` | `string` | `"true"` | `picatinny.startup.banner.enabled` |
| `DiagnosticsEnabled` | `string` | `"false"` | `picatinny.diagnostics.enabled` |

## Language and build-tool inputs

Each input below is declared only in the templates that use the corresponding language or build tool.

| Input | Type | Default | Templates | Target |
| --- | --- | --- | --- | --- |
| `ScalaVersion` | `string` | `2.13.18` | `scala-sbt`, `scala-gradle` | Scala compiler version in `build.sbt` / `build.gradle`. |
| `JavaVersion` | `string` | `"17"` | `scala-gradle`, `java-maven`, `java-gradle`, `kotlin-maven`, `kotlin-gradle` | Java source/target release or JVM target version. |
| `KotlinVersion` | `string` | `2.4.10` | `kotlin-maven`, `kotlin-gradle` | Kotlin plugin, `kotlin-maven-plugin`, and `kotlin-stdlib` version. |
| `SbtVersion` | `string` | `1.12.15` | `scala-sbt` | `sbt.version` in `project/build.properties`. |
| `MavenVersion` | `string` | `3.9.16` | `java-maven`, `kotlin-maven` | Maven distribution version in `.mvn/wrapper/maven-wrapper.properties`. |
| `GradleWrapperVersion` | `string` | `8.14.5` | `scala-gradle`, `java-gradle`, `kotlin-gradle` | Gradle distribution version in `gradle/wrapper/gradle-wrapper.properties`. |
| `SbtGatlingVersion` | `string` | `4.19.1` | `scala-sbt` | `io.gatling:gatling-sbt` plugin in `project/plugins.sbt`. |
| `SbtScalafmtVersion` | `string` | `2.6.2` | `scala-sbt` | `org.scalameta:sbt-scalafmt` plugin in `project/plugins.sbt`. |
| `GatlingMavenPluginVersion` | `string` | `4.21.10` | `java-maven`, `kotlin-maven` | `io.gatling:gatling-maven-plugin` version in `pom.xml`. |
| `GatlingGradlePluginVersion` | `string` | `3.13.5.4` | `scala-gradle`, `java-gradle`, `kotlin-gradle` | `io.gatling.gradle` plugin version in `build.gradle` / `build.gradle.kts` (tracks `GatlingVersion` `3.13.5.x`). |

## Optional plugin inputs (all templates)

### Enable flags and dependency pins

| Input | Type | Default | Target |
| --- | --- | --- | --- |
| `KafkaPluginEnabled` | `string` | `"false"` | Enables `plugins/kafka` overlay, `simulation.conf` Kafka keys, Confluent repo, and Kafka dependencies. |
| `KafkaPluginVersion` | `string` | `1.3.0` | `org.galaxio:gatling-kafka-plugin_2.13` version. |
| `KafkaStreamsVersion` | `string` | `3.9.2` | `org.apache.kafka:kafka-streams` version (resolved from Maven Central; matches the version pulled transitively by `gatling-kafka-plugin` `1.3.0`). |
| `JdbcPluginEnabled` | `string` | `"false"` | Enables `plugins/jdbc` overlay, `simulation.conf` DB keys, and JDBC/PostgreSQL dependencies. |
| `JdbcPluginVersion` | `string` | `1.5.0` | `org.galaxio:gatling-jdbc-plugin_2.13` version. |
| `PostgresDriverVersion` | `string` | `42.7.13` | `org.postgresql:postgresql` driver version. |
| `AmqpPluginEnabled` | `string` | `"false"` | Enables `plugins/amqp` overlay, `simulation.conf` AMQP keys, and AMQP dependency. |
| `AmqpPluginVersion` | `string` | `1.3.0` | `org.galaxio:gatling-amqp-plugin_2.13` version. |

### Plugin connection inputs

Written to `simulation.conf` only when the corresponding `*PluginEnabled` input is `"true"`:

| Input | Type | Default | Plugin | `simulation.conf` key |
| --- | --- | --- | --- | --- |
| `KafkaUrl` | `string` | `localhost:9092` | Kafka | `kafkaUrl` |
| `KafkaTopic` | `string` | `myTopic` | Kafka | `kafkaTopic` |
| `DbUrl` | `string` | `jdbc:postgresql://localhost:5432/postgres` | JDBC | `dbUrl` |
| `DbUser` | `string` | `postgres` | JDBC | `dbUser` |
| `DbPassword` | `string` | `postgres` | JDBC | `dbPassword` |
| `AmqpHost` | `string` | `localhost` | AMQP | `amqpHost` |
| `AmqpPort` | `string` | `"5672"` | AMQP | `amqpPort` |
| `AmqpLogin` | `string` | `guest` | AMQP | `amqpLogin` |
| `AmqpPassword` | `string` | `guest` | AMQP | `amqpPassword` |
| `AmqpQueue` | `string` | `my_queue` | AMQP | `amqpQueue` |

### Hardcoded starter plugin protocol settings

Set in `<NameWord>.scala` / `Performance.java` / `Performance.kt` when a plugin is enabled (not template inputs):

| Plugin | Setting | Value |
| --- | --- | --- |
| Kafka | `ProducerConfig.ACKS_CONFIG` | `"1"` |
| Kafka | Key & value serializer | `org.apache.kafka.common.serialization.StringSerializer` |
| JDBC | `connectionTimeout` | `10 seconds` |
| AMQP | `vhost` | `"/"` |
| AMQP | `replyTimeout` | `10000` ms (`10 seconds`) |
| AMQP | `consumerThreadsCount` | `1` |
| AMQP | Delivery mode | Persistent (`usePersistentDeliveryMode`) |

## Template engine and placeholder syntax

Every template manifest declares `engine: go-template`. `galaxio-cli` evaluates Go `text/template` expressions in:

- **File paths:** e.g. `files/src/test/scala/{{ .PackagePath }}/{{ .NameWord }}/Debug.scala`
- **File contents:** e.g. `{{ .Name }}`, `{{ .Package }}`, and conditional blocks `{{- if eq .KafkaPluginEnabled "true" }}...{{- end }}`
- **Overlay rules in `galaxio-template.yaml`:**

```yaml
files:
  - from: files
    to: .
  - from: plugins/kafka
    to: .
    if: '{{ .KafkaPluginEnabled }}'
  - from: plugins/jdbc
    to: .
    if: '{{ .JdbcPluginEnabled }}'
  - from: plugins/amqp
    to: .
    if: '{{ .AmqpPluginEnabled }}'
```

## Runtime Logback properties

Generated projects read these JVM system properties or environment variables in `logback.xml`:

| Property | Default / Trigger | Effect |
| --- | --- | --- |
| `CONSOLE_LOGGING` | `ON` enables `CONSOLE`; `OFF` suppresses `BANNER` | Controls console appender and Picatinny banner output. |
| `FILE_LOGGING` | `ON` enables `ASYNC_FILE` | Writes rolling logs (`100MB` max file, `5` history, `500MB` cap) to `target/gatling-%d{yyyy-MM-dd}.%i.log`. |
| `GRAYLOG_LOGGING` | `ON` attaches `ASYNC_GELF` to root | Routes root logger to `ASYNC_GELF`. |
| `ROOT_LOGGING_LEVEL` | `ERROR` | Sets root Logback level. |
| `PROJECT` | `debug` | Prefix token used in `CONSOLE` and `FILE` encoder patterns. |

For instructions on passing inputs and enabling plugins, see [Customize Project Identity and Tool Versions](../how-to/customize-inputs.md) and [Enable Optional Kafka, JDBC, and AMQP Plugins](../how-to/enable-plugins.md). For why `Package`/`PackagePath`, `Name`/`NameWord`, and starter plugin defaults behave this way, see [Design Decisions and Invariants](../explanation/design-decisions.md).
