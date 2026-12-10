# templates-gatling

Gatling performance testing template pack for `galaxio-cli`, providing Scala, Java, and Kotlin templates across sbt, Maven, and Gradle with optional Kafka, JDBC, and AMQP plugin overlays.

## Quick Start

```bash
# 1. Install galaxio CLI
curl -fsSL https://raw.githubusercontent.com/galax-io/galaxio-cli/main/scripts/install.sh | sh

# 2. Scaffold a project
galaxio template init gatling/scala-sbt --set Name=my-service -d ./perf-tests

# 3. Compile
cd perf-tests && sbt -batch Gatling/compile
```

For a step-by-step walkthrough from installation to running the `Debug` simulation, follow [Scaffold and run your first Gatling project](docs/tutorials/first-gatling-project.md).

## Documentation

Full documentation lives under [`docs/`](docs/README.md), organized into four sections:

- **[Tutorials](docs/tutorials/README.md)** — Guided, step-by-step lesson for scaffolding and running your first Gatling project.
- **[How-to Guides](docs/how-to/README.md)** — Goal-oriented recipes for customizing inputs, enabling Kafka/JDBC/AMQP plugins, troubleshooting builds, and verifying templates locally.
- **[Reference](docs/reference/README.md)** — Authoritative specifications for all six templates, every `galaxio-template.yaml` input, runtime configuration files, and CI/release scripts.
- **[Explanation](docs/explanation/README.md)** — Architecture diagrams and design rationale behind coupled inputs, plugin defaults, logging, and immutable releases.

## Templates

| Name | Language | Build tool |
| --- | --- | --- |
| `scala-sbt` | Scala | sbt |
| `scala-gradle` | Scala | Gradle |
| `java-maven` | Java | Maven |
| `java-gradle` | Java | Gradle |
| `kotlin-maven` | Kotlin | Maven |
| `kotlin-gradle` | Kotlin | Gradle |

See [Templates and Pack Reference](docs/reference/templates.md) for generated project layouts, simulation classes, and build commands.

## Compatibility

<!-- compat-table-start -->
> **Auto-generated** — do not edit this block manually. Run `bash .github/scripts/update-readme-compat.sh` to refresh.

### Render-time vs runtime versions

**Pack version** (`0.16.6`) is render-time metadata: `galaxio-cli` resolves this
version when you run `galaxio template init gatling/<template>` and downloads the matching pack
from the registry.

**Gatling** and **Picatinny** versions are *default runtime dependency values* injected into the
generated project's build file. Override any of them at render time with `--set Flag=value`:

```bash
galaxio template init gatling/scala-sbt \
  --set GatlingVersion=3.14.0 \
  --set GatlingPicatinnyVersion=1.13.0
```

The pack uses `apiVersion: galaxio.io/v1`. Consult the
[galaxio-cli releases](https://github.com/galax-io/galaxio-cli/releases) for the minimum
compatible CLI version.

### Version table

Pack `0.16.6` · Gatling `3.13.5` · Picatinny `1.25.0`

| Template | Language | Build tool | Template version | Gatling | Picatinny |
|---|---|---|---|---|---|
| `scala-sbt` | Scala | sbt | `0.4.1` | `3.13.5` | `1.25.0` |
| `scala-gradle` | Scala | Gradle | `0.4.1` | `3.13.5` | `1.25.0` |
| `java-maven` | Java | Maven | `0.4.0` | `3.13.5` | `1.25.0` |
| `java-gradle` | Java | Gradle | `0.4.0` | `3.13.5` | `1.25.0` |
| `kotlin-maven` | Kotlin | Maven | `0.4.0` | `3.13.5` | `1.25.0` |
| `kotlin-gradle` | Kotlin | Gradle | `0.4.0` | `3.13.5` | `1.25.0` |

All templates share the same Gatling and Picatinny defaults; the script validates this on every run.
See [`galaxio-pack.yaml`](galaxio-pack.yaml) for the authoritative template version list.
<!-- compat-table-end -->

## Inputs

Pass inputs with `--set Key=Value` or `--values <file>.yaml`. See [Template Inputs and Syntax Reference](docs/reference/inputs.md) for all runtime, simulation, and plugin connection inputs.

### Common inputs (all templates)

<!-- inputs-common-start -->
> **Auto-generated** — do not edit this block manually. Run `bash .github/scripts/update-readme-compat.sh` to refresh.

| Input | Default | Notes |
| --- | --- | --- |
| `Name` | `myservice` | Project name used in the README and build descriptor. |
| `NameWord` | `myservice` | Name as a valid identifier — used in package/class names. Must not contain spaces or hyphens. |
| `Package` | `org.galaxio.performance` | Base package for generated sources. |
| `PackagePath` | `org/galaxio/performance` | `Package` with dots replaced by `/`. Must stay in sync — see note below. |
| `GatlingVersion` | `3.13.5` | Gatling version injected into the build file. |
| `GatlingPicatinnyVersion` | `1.25.0` | Galaxio Gatling Picatinny library version. |
| `BaseUrl` | `http://localhost` | Target base URL written to `simulation.conf`. |
| `Intensity` | `60 rpm` | Default load intensity written to `simulation.conf`. |
<!-- inputs-common-end -->

> **Keep coupled inputs in sync:**
> - `PackagePath` must match `Package` with `.` replaced by `/` (for example `Package=org.example.perf` and `PackagePath=org/example/perf`).
> - `NameWord` must be a valid Java/Scala/Kotlin identifier without spaces or hyphens (for example `Name=orders-api` and `NameWord=ordersApi`).
>
> See [How to customize project identity and toolchain versions](docs/how-to/customize-inputs.md).

### Language and build-tool inputs

<!-- inputs-langtool-start -->
> **Auto-generated** — do not edit this block manually. Run `bash .github/scripts/update-readme-compat.sh` to refresh.

| Input | Templates | Default |
| --- | --- | --- |
| `ScalaVersion` | `scala-sbt`, `scala-gradle` | `2.13.18` |
| `JavaVersion` | `java-*`, `kotlin-*`, `scala-gradle` | `17` |
| `KotlinVersion` | `kotlin-maven`, `kotlin-gradle` | `2.4.10` |
| `SbtVersion` | `scala-sbt` | `1.12.15` |
| `MavenVersion` | `java-maven`, `kotlin-maven` | `3.9.16` |
| `GradleWrapperVersion` | `*-gradle` | `8.14.5` |
| `SbtGatlingVersion` | `scala-sbt` | `4.19.1` |
| `SbtScalafmtVersion` | `scala-sbt` | `2.6.2` |
| `GatlingMavenPluginVersion` | `java-maven`, `kotlin-maven` | `4.21.10` |
| `GatlingGradlePluginVersion` | `*-gradle` | `3.13.5.4` |

`GatlingGradlePluginVersion` tracks the Gatling version it supports, so it stays on the
`3.13.5.x` line for as long as `GatlingVersion` is `3.13.5`.
<!-- inputs-langtool-end -->

### Optional plugin modules

Each template includes conditional `plugins/kafka/`, `plugins/jdbc/`, and `plugins/amqp/` overlays enabled via `<Plugin>PluginEnabled=true`.

<!-- inputs-plugins-start -->
> **Auto-generated** — do not edit this block manually. Run `bash .github/scripts/update-readme-compat.sh` to refresh.

| Plugin | Enable input | Version input | Default |
| --- | --- | --- | --- |
| Kafka | `KafkaPluginEnabled` | `KafkaPluginVersion` | `1.3.0` |
| JDBC | `JdbcPluginEnabled` | `JdbcPluginVersion` | `1.5.0` |
| AMQP | `AmqpPluginEnabled` | `AmqpPluginVersion` | `1.3.0` |

The JDBC overlay also pulls the PostgreSQL driver, pinned by `PostgresDriverVersion`
(`42.7.13`), and the Kafka overlay pins `org.apache.kafka:kafka-streams` with
`KafkaStreamsVersion` (`3.9.2`) — see the note below.
<!-- inputs-plugins-end -->

> **Note on Kafka and `packages.confluent.io`:** From `gatling-kafka-plugin` `1.3.0`, `kafka-clients` and `kafka-streams-scala` resolve from Maven Central. Generated Kafka builds still declare `https://packages.confluent.io/maven/` for `KafkaPluginVersion < 1.3.0` and optional Schema-Registry Avro serializers — see [How to test Kafka, PostgreSQL (JDBC), or RabbitMQ (AMQP) alongside HTTP](docs/how-to/enable-plugins.md) and [About design decisions and pack invariants](docs/explanation/design-decisions.md).

## Pack & Development

The pack manifest is [`galaxio-pack.yaml`](galaxio-pack.yaml).

- **Local validation, smoke tests, and Docker integration tests:** see [How to verify template changes locally before opening a PR](docs/how-to/verify-templates-locally.md).
- **Versioning, CI jobs, and tag-driven releases:** see [Scripts, CI Workflows, and Versioning Reference](docs/reference/ci-and-scripts.md).
- **Render or build failures:** see [How to troubleshoot render and compilation errors](docs/how-to/troubleshoot-render-and-build.md).
