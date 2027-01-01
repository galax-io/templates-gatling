# Template Inputs Reference

This page lists every user-facing input supported across the six `gatling` templates, along with starter plugin settings and runtime Logback properties. All inputs have `type: string`.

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
| `GatlingPicatinnyVersion` | `string` | `1.32.1` | `org.galaxio:gatling-picatinny_2.13` (Scala suffix `_2.13` across all six templates). |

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

## Scenario inputs (`scala-sbt`)

These inputs name the scenario that `Debug`, `Stability`, and `MaxPerformance` run. `galaxio generate --init` passes all three, so that the simulations run the scenario it generates. With the defaults, the project sends the example request `GET /`.

| Input | Type | Default | Constraint / Effect |
| --- | --- | --- | --- |
| `ScenarioObject` | `string` | `HttpScenario` | Object in the package `<Package>.<NameWord>.scenarios` whose `apply()` returns a `ScenarioBuilder`. All three simulations run it. |
| `DebugRequests` | `string` | `"1"` | The least number of successful requests for `Debug` to pass: `global.successfulRequests.count.gte(<DebugRequests>)`. The requests of enabled plugins count too. |
| `HttpExampleEnabled` | `string` | `"true"` | Renders the example `cases/HttpActions.scala` and `scenarios/HttpScenario.scala`. With `"false"`, set `ScenarioObject` to a scenario of your own: the simulations do not compile without one. |

## Optional plugin inputs (all templates)

### Enable flags and dependency pins

| Input | Type | Default | Target |
| --- | --- | --- | --- |
| `KafkaPluginEnabled` | `string` | `"false"` | Enables `plugins/kafka` overlay, `simulation.conf` Kafka keys, Confluent repo, and Kafka dependencies. |
| `KafkaPluginVersion` | `string` | `2.2.0` | `org.galaxio:gatling-kafka-plugin_2.13` version. |
| `KafkaStreamsVersion` | `string` | `3.9.2` | Deprecated, has no effect: `gatling-kafka-plugin` does not use Kafka Streams, so the overlay does not add it. |
| `JdbcPluginEnabled` | `string` | `"false"` | Enables `plugins/jdbc` overlay, `simulation.conf` DB keys, and JDBC/PostgreSQL dependencies. |
| `JdbcPluginVersion` | `string` | `1.8.0` | `org.galaxio:gatling-jdbc-plugin_2.13` version. |
| `PostgresDriverVersion` | `string` | `42.7.13` | `org.postgresql:postgresql` driver version. |
| `AmqpPluginEnabled` | `string` | `"false"` | Enables `plugins/amqp` overlay, `simulation.conf` AMQP keys, and AMQP dependency. |
| `AmqpPluginVersion` | `string` | `1.5.0` | `org.galaxio:gatling-amqp-plugin_2.13` version. |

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
