# Templates and Pack Reference

This page describes the `gatling` template pack manifest (`galaxio-pack.yaml`), the six renderable templates, and the layout and entry points of the projects they generate.

## Pack manifest (`galaxio-pack.yaml`)

| Field | Value |
| --- | --- |
| `apiVersion` | `galaxio.io/v1` |
| `kind` | `TemplatePack` |
| `name` | `gatling` |
| `version` | `0.16.6` |
| `description` | `Gatling performance testing templates` |

Each entry under `templates` maps a template name to its version and directory:

| Template | Version | Path | Language | Build tool |
| --- | --- | --- | --- | --- |
| `scala-sbt` | `0.4.1` | `scala-sbt` | Scala | sbt |
| `scala-gradle` | `0.4.1` | `scala-gradle` | Scala | Gradle |
| `java-maven` | `0.4.0` | `java-maven` | Java | Maven |
| `java-gradle` | `0.4.0` | `java-gradle` | Java | Gradle |
| `kotlin-maven` | `0.4.0` | `kotlin-maven` | Kotlin | Maven |
| `kotlin-gradle` | `0.4.0` | `kotlin-gradle` | Kotlin | Gradle |

All six template manifests declare `apiVersion: galaxio.io/v1`, `kind: Template`, and `engine: go-template`.

## Generated project structure

Every template renders `files/` unconditionally and applies conditional plugin overlays under `plugins/kafka/`, `plugins/jdbc/`, and `plugins/amqp/` when the corresponding `*PluginEnabled` input evaluates to `"true"`.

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
| `cases/HttpActions.<ext>` | HTTP `GET /` action expecting status `200`. |
| `scenarios/HttpScenario.<ext>` | `Http Scenario` executing `HttpActions`. |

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
