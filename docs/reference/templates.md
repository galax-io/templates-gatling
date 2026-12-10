# Generated Project Layout and Commands Reference

Supported templates and current default versions live in the [README Compatibility table](../../README.md#version-table).

## Generated project structure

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

Under `<sourceRoot>/<PackagePath>/<NameWord>/`, every template renders:

| File | Role |
| --- | --- |
| `Debug.<ext>` | Single-user smoke simulation (`atOnceUsers(1)` per enabled scenario). |
| `Stability.<ext>` | Constant-rate simulation (`rampUsersPerSec` followed by `constantUsersPerSec`). |
| `MaxPerformance.<ext>` | Stepped ramp simulation (`incrementUsersPerSec` across `stagesNumber` levels). |
| `cases/HttpActions.<ext>` | HTTP `GET /` action expecting status `200`. |
| `scenarios/HttpScenario.<ext>` | `Http Scenario` executing `HttpActions`. |

Protocol builders and IDE runners differ by language:

- **Scala (`scala-sbt`, `scala-gradle`):** `<NameWord>.scala` declares `package object <NameWord>` under `package <Package>` with `httpProtocol` and enabled plugin protocols; `GatlingRunner.scala` provides a `main` entry point running `Debug`; `.scalafmt.conf` is placed in the project root.
- **Java (`java-maven`, `java-gradle`) and Kotlin (`kotlin-maven`, `kotlin-gradle`):** `Performance.java` / `Performance.kt` under `package <Package>.<NameWord>` defines `httpProtocol` and enabled plugin protocols.

### Conditional plugin overlay files

When `<Plugin>PluginEnabled=true`, the corresponding overlay adds files and protocol builders (`false` omits both files and dependencies):

| Plugin | Enable input | Overlay files added | Protocol builder added |
| --- | --- | --- | --- |
| Kafka | `KafkaPluginEnabled` | `cases/KafkaActions.<ext>`, `scenarios/KafkaScenario.<ext>` | `kafkaProtocol` |
| JDBC | `JdbcPluginEnabled` | `cases/JdbcActions.<ext>`, `scenarios/JdbcScenario.<ext>` | `jdbcProtocol` |
| AMQP | `AmqpPluginEnabled` | `cases/AmqpActions.<ext>`, `scenarios/AmqpScenario.<ext>` | `amqpProtocol` |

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
| `simulation.conf` | HOCON settings (`baseUrl`, `baseAuthUrl`, `wsBaseUrl`, load parameters, enabled plugin keys, banner/diagnostics toggles). See [Simulation inputs](inputs.md#runtime-simulation-and-logging-inputs-all-templates). |
| `gatling.conf` | `gatling.data.writers = [console, file, graphite]`, reading Graphite connection settings from `GRAPHITE_HOST`, `GRAPHITE_PORT`, and `INFLUX_PREFIX`. |
| `logback.xml` | Console, rolling file (`target/gatling-%d{yyyy-MM-dd}.%i.log`), GELF appenders, and `org.galaxio.gatling.diagnostics` logger controlled via JVM properties/env vars (see [Runtime Logback properties](inputs.md#runtime-logback-properties)). |

## Build and simulation commands

| Build tool | Compile command | Run `Debug` simulation command |
| --- | --- | --- |
| sbt (`scala-sbt`) | `sbt -batch Gatling/compile` | `sbt -batch "Gatling/testOnly <Package>.<NameWord>.Debug"` |
| Maven (`java-maven`, `kotlin-maven`) | `./mvnw -q test-compile` | `./mvnw -q gatling:test -Dgatling.simulationClass=<Package>.<NameWord>.Debug` |
| Gradle (`scala-gradle`, `java-gradle`, `kotlin-gradle`) | `./gradlew --no-daemon gatlingClasses` | `./gradlew --no-daemon gatlingRun --simulation=<Package>.<NameWord>.Debug` |
