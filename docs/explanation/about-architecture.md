# About the templates-gatling architecture

`templates-gatling` does not execute performance tests itself; it ships blueprints that `galaxio-cli` turns into standalone Scala, Java, or Kotlin projects on a user's machine. Separating template authoring from project execution shapes every layer of the repository.

## Why the pack is split into base files and overlays

Each of the six supported language and build-tool combinations (`scala-sbt`, `scala-gradle`, `java-maven`, `java-gradle`, `kotlin-maven`, `kotlin-gradle`) lives in its own directory rather than being generated from a shared meta-template. Keeping six explicit trees means a Gradle build file, a Maven `pom.xml`, and an sbt `Dependencies.scala` can stay idiomatic for their ecosystem without conditional spaghetti across build tools.

Within each template, protocol support for Kafka, JDBC, and AMQP lives in separate `plugins/<name>/` overlay directories instead of inside `files/`. When a user leaves those plugins disabled, none of the extra `Actions` or `Scenario` source files leak into the generated project, while shared files such as `simulation.conf`, `Debug`, `Stability`, `MaxPerformance`, and the build descriptor use Go `text/template` conditionals to wire only the enabled protocols.

## System context

At render time, `galaxio-cli` reads the pack manifest (`galaxio-pack.yaml`) and template manifests (`*/galaxio-template.yaml`) to produce a project directory. Once rendered, `templates-gatling` is no longer involved: the generated project resolves its runtime libraries from public artifact repositories and drives traffic against the user's target systems.

```mermaid
C4Context
  title System Context — templates-gatling
  Person(eng, "Performance Engineer", "Scaffolds and runs Gatling load tests for services")
  Person(contrib, "Pack Maintainer", "Updates templates, plugin defaults, and releases")
  System(pack, "templates-gatling", "Six Gatling project templates and Kafka/JDBC/AMQP overlays")
  System_Ext(cli, "galaxio-cli", "Renders galaxio.io/v1 packs using Go text/template")
  System_Ext(repos, "Artifact Repositories", "Maven Central and packages.confluent.io hosting Gatling, Picatinny, and plugins")
  System_Ext(targets, "Target Infrastructure", "HTTP services, Kafka, PostgreSQL, and AMQP systems under test")
  Rel(eng, cli, "Runs galaxio template init")
  Rel(cli, pack, "Downloads and renders template files")
  Rel(eng, targets, "Runs generated Gatling simulations against", "HTTP / Kafka / JDBC / AMQP")
  Rel(targets, repos, "Generated build resolves dependencies from", "HTTPS")
  Rel(contrib, pack, "Validates with smoke and integration suites")
```

## Runtime and verification containers

Inside a rendered project, Gatling simulations delegate protocol setup to `gatling-picatinny`, which reads HOCON configuration from `simulation.conf` (with `-D` JVM overrides) and emits startup banners and JVM diagnostics through SLF4J (`org.galaxio.gatling.diagnostics`). Because generated projects only prove their worth when compiled and executed, CI and local integration checks pair the rendered `scala-sbt` project with containerized WireMock, PostgreSQL, RabbitMQ, and Redpanda instances rather than mocking transport layers.

```mermaid
C4Container
  title Container — Rendered Gatling Project and Verification Stack
  Person(eng, "Performance Engineer", "Runs Debug, Stability, or MaxPerformance simulations")
  Container_Boundary(proj, "Rendered Gatling Project") {
    Container(sims, "Simulations & Scenarios", "Gatling / Picatinny (Scala, Java, or Kotlin)", "Executes HTTP and optional Kafka, JDBC, and AMQP workloads")
    Container(cfg, "HOCON & Logback Config", "simulation.conf, gatling.conf, logback.xml", "Provides runtime parameters, data writers, and banner logging")
  }
  Container_Boundary(stack, "Verification & Target Stack") {
    Container(wiremock, "WireMock", "wiremock/wiremock:3.10.0", "Serves catch-all HTTP 200 responses for smoke and integration runs")
    ContainerDb(postgres, "PostgreSQL", "postgres:16-alpine", "Receives JDBC DDL/query traffic")
    Container(rabbitmq, "RabbitMQ", "rabbitmq:3-management-alpine", "Receives AMQP messages")
    Container(redpanda, "Redpanda", "redpandadata/redpanda:v24.3.1", "Receives Kafka topic messages")
  }
  Rel(eng, sims, "Invokes via sbt, Maven, or Gradle")
  Rel(sims, cfg, "Reads settings and logging rules from")
  Rel(sims, wiremock, "Sends HTTP requests to", "HTTP")
  Rel(sims, postgres, "Executes SQL statements on", "JDBC")
  Rel(sims, rabbitmq, "Publishes messages to", "AMQP")
  Rel(sims, redpanda, "Produces records to", "Kafka")
```

## Why runtime libraries stay decoupled from pack releases

The pack version in `galaxio-pack.yaml` identifies the structure and defaults of the template files themselves, whereas Gatling, Picatinny, and plugin versions are template inputs injected into generated build files. Keeping them as overridable inputs lets teams adopt a new Gatling or plugin patch immediately via `--set` or `--values` without waiting for a new pack release, while still giving every fresh project a tested set of compatible defaults.

For concrete file layouts and template commands, see [Templates and Pack Reference](../reference/templates.md). For the rationale behind coupled inputs, plugin defaults, and generated documentation blocks, see [About design decisions and pack invariants](design-decisions.md).
