# Templates and Pack Reference

This page describes the six renderable templates in the `gatling` pack (`scala-sbt`, `scala-gradle`, `java-maven`, `java-gradle`, `kotlin-maven`, `kotlin-gradle`) and the layout and entry points of the projects they generate. For current pack and template versions, see the [README Compatibility table](../../README.md#version-table).

## Generated project structure

Every template renders base project files and applies conditional overlays under `plugins/kafka/`, `plugins/jdbc/`, and `plugins/amqp/` when the corresponding `*PluginEnabled` input evaluates to `"true"`. In `scala-sbt`, the example request `GET /` is an overlay too, `examples/http/`: `HttpExampleEnabled` turns it on, and it is on by default.

### Build files and paths by template

| Template | Build descriptor(s) | Source root | Resource root | HTML report output |
| --- | --- | --- | --- | --- |
| `scala-sbt` | `build.sbt`, `project/Dependencies.scala`, `project/build.properties`, `project/plugins.sbt` | `src/test/scala/<PackagePath>/<NameWord>/` | `src/test/resources/` | `target/gatling/<simulation>-<timestamp>/index.html` |
| `scala-gradle` | `build.gradle`, `settings.gradle`, `gradle/wrapper/*`, `gradlew`, `gradlew.bat` | `src/gatling/scala/<PackagePath>/<NameWord>/` | `src/gatling/resources/` | `build/reports/gatling/<simulation>-<timestamp>/index.html` |
| `java-maven` | `pom.xml`, `.mvn/wrapper/maven-wrapper.properties`, `mvnw`, `mvnw.cmd` | `src/test/java/<PackagePath>/<NameWord>/` | `src/test/resources/` | `target/gatling/<simulation>-<timestamp>/index.html` |
| `java-gradle` | `build.gradle`, `settings.gradle`, `gradle/wrapper/*`, `gradlew`, `gradlew.bat` | `src/gatling/java/<PackagePath>/<NameWord>/` | `src/gatling/resources/` | `build/reports/gatling/<simulation>-<timestamp>/index.html` |
| `kotlin-maven` | `pom.xml`, `.mvn/wrapper/maven-wrapper.properties`, `mvnw`, `mvnw.cmd` | `src/test/kotlin/<PackagePath>/<NameWord>/` | `src/test/resources/` | `target/gatling/<simulation>-<timestamp>/index.html` |
| `kotlin-gradle` | `build.gradle.kts`, `settings.gradle.kts`, `gradle/wrapper/*`, `gradlew`, `gradlew.bat` | `src/gatling/kotlin/<PackagePath>/<NameWord>/` | `src/gatling/resources/` | `build/reports/gatling/<simulation>-<timestamp>/index.html` |

The generated project `version` in every build descriptor is `0.1.0`.

### Generated source files

In the source root `<sourceRoot>/<PackagePath>/<NameWord>/`, every template renders:

| File | Role |
| --- | --- |
| `Debug.<ext>` | Single-user smoke simulation (`atOnceUsers(1)` per enabled scenario). |
| `Stability.<ext>` | Constant-rate simulation (`rampUsersPerSec` followed by `constantUsersPerSec`). |
| `MaxPerformance.<ext>` | Stepped ramp simulation (`incrementUsersPerSec` across `stagesNumber` levels). |
| `cases/HttpActions.<ext>` | HTTP `GET /` action expecting status `200`. In `scala-sbt`, only with `HttpExampleEnabled` `"true"` (the default). |
| `scenarios/HttpScenario.<ext>` | `Http Scenario` executing `HttpActions`. In `scala-sbt`, only with `HttpExampleEnabled` `"true"` (the default). |

Protocol builders and IDE runner files differ by language:

- **Scala templates (`scala-sbt`, `scala-gradle`):**
  - `<NameWord>.scala` declares `package object <NameWord>` under `package <Package>` containing `httpProtocol` and enabled plugin protocols (`kafkaProtocol`, `jdbcProtocol`, `amqpProtocol`).
  - `GatlingRunner.scala` provides a `main` entry point that runs `Debug` via `io.gatling.app.Gatling` with results folder `results` and launcher `sbt` (`scala-sbt`) or `gradle` (`scala-gradle`).
  - `.scalafmt.conf` is included in the project root.
- **Java templates (`java-maven`, `java-gradle`) and Kotlin templates (`kotlin-maven`, `kotlin-gradle`):**
  - `Performance.java` / `Performance.kt` under `package <Package>.<NameWord>` defines `httpProtocol` and enabled plugin protocols.

### Conditional plugin overlay files

When enabled, each plugin overlay adds one action file under `cases/` and one scenario file under `scenarios/`:

| Plugin | Enable input | Overlay files added | Protocol builder added |
| --- | --- | --- | --- |
| Kafka | `KafkaPluginEnabled` | `cases/KafkaActions.<ext>`, `scenarios/KafkaScenario.<ext>` | `kafkaProtocol` |
| JDBC | `JdbcPluginEnabled` | `cases/JdbcActions.<ext>`, `scenarios/JdbcScenario.<ext>` | `jdbcProtocol` |
| AMQP | `AmqpPluginEnabled` | `cases/AmqpActions.<ext>`, `scenarios/AmqpScenario.<ext>` | `amqpProtocol` |

When a `*PluginEnabled` input is `"false"` (the default), those overlay files and their build dependencies are omitted from the rendered project.

## Generated simulation behavior

| Simulation | Startup utility call | Injection profile | Duration cap | Assertions |
| --- | --- | --- | --- | --- |
| `Debug` | `Utility.diagnostics()` | `atOnceUsers(1)` per enabled scenario | `testDuration` | `global.failedRequests.count.lte(0)`, `global.successfulRequests.count.gte(1)` |
| `Stability` | `Utility.banner(injector)` | `rampUsersPerSec(0)` to `intensity` during `rampDuration`, then `constantUsersPerSec(intensity)` during `stageDuration` | `testDuration` | None |
| `MaxPerformance` | `Utility.banner(injector)` | `incrementUsersPerSec(intensity / stagesNumber)` for `stagesNumber` stages, each lasting `stageDuration` with `rampDuration` ramps, starting from `0` | `testDuration` | None |

The simulations run `HttpScenario` and the scenarios of the enabled plugins. In `scala-sbt`, `ScenarioObject` names another scenario to run instead of `HttpScenario`, and `DebugRequests` replaces the `1` in the assertion of `Debug`: see [Scenario inputs](inputs.md#scenario-inputs-scala-sbt).

## Generated resource files

Under `<resourceRoot>`:

| File | Contents |
| --- | --- |
| `simulation.conf` | HOCON parameters (`baseUrl`, `baseAuthUrl`, `wsBaseUrl`, `intensity`, `stagesNumber`, `rampDuration`, `stageDuration`, `testDuration`, `pacing`, `scenarioName`, enabled plugin connection keys, `picatinny.startup.banner.enabled`, `picatinny.diagnostics.enabled`). |
| `gatling.conf` | Gatling engine configuration with `gatling.data.writers = [console, file, graphite]` and Graphite host/port/prefix read from `GRAPHITE_HOST`, `GRAPHITE_PORT`, and `INFLUX_PREFIX`. |
| `logback.xml` | SLF4J/Logback configuration with `NopStatusListener`, conditional `CONSOLE` (`CONSOLE_LOGGING=ON`), `ASYNC_FILE` (`FILE_LOGGING=ON`, writing `target/gatling-%d{yyyy-MM-dd}.%i.log`), `ASYNC_GELF` (`GRAYLOG_LOGGING=ON`), `ROOT_LOGGING_LEVEL` (default `ERROR`), and the `org.galaxio.gatling.diagnostics` logger bound to `BANNER` (unless `CONSOLE_LOGGING` contains `OFF`) and `ASYNC_FILE` (when `FILE_LOGGING` contains `ON`). |

## Build and simulation commands

| Build tool | Compile command | Run `Debug` simulation command |
| --- | --- | --- |
| sbt (`scala-sbt`) | `sbt -batch Gatling/compile` | `sbt -batch "Gatling/testOnly <Package>.<NameWord>.Debug"` |
| Maven (`java-maven`, `kotlin-maven`) | `./mvnw -q test-compile` | `./mvnw -q gatling:test -Dgatling.simulationClass=<Package>.<NameWord>.Debug` |
| Gradle (`scala-gradle`, `java-gradle`, `kotlin-gradle`) | `./gradlew --no-daemon gatlingClasses` | `./gradlew --no-daemon gatlingRun --simulation=<Package>.<NameWord>.Debug` |

All templates configure `org.codehaus.janino:janino:3.1.12` so Logback `<if>` conditions evaluate at runtime.

For input signatures and defaults, see [Template Inputs Reference](inputs.md). For instructions on enabling plugins or troubleshooting renders, see [How-to Guides](../how-to/README.md).
