# About design decisions and pack invariants

Several details in `templates-gatling` look redundant at first glance—such as asking for both `Package` and `PackagePath`, generating parts of `README.md` via script, or enabling `packages.confluent.io` when `gatling-kafka-plugin` already resolves from Maven Central. Each exists to prevent a specific class of silent breakage.

## Why `Package`/`PackagePath` and `Name`/`NameWord` are separate inputs

Users naturally expect a single `Package` or `Name` input to suffice. However, template manifests are treated as a stable public contract: existing users pass `--set` flags and `--values` files in CI pipelines and scripts. Deriving `PackagePath` or `NameWord` automatically in a way that alters how existing inputs behave would silently break existing automation or fail on edge cases like hyphenated service names (`orders-api`) versus valid JVM identifiers (`ordersApi`).

Keeping both halves explicit avoids guesswork in Go `text/template` path interpolation and keeps template manifests predictable across Scala, Java, and Kotlin. The trade-off is that users overriding one half must override its counterpart, which is why the smoke test suite tests `--set Name=... --set NameWord=...` explicitly.

## Why `README.md` tables are generated rather than hand-edited

Earlier hand-maintained compatibility and input tables drifted out of sync across the six templates whenever a single manifest bumped a library version. Instead of relying on review discipline, `.github/scripts/update-readme-compat.sh` treats `galaxio-pack.yaml` and all six `*/galaxio-template.yaml` manifests as the single source of truth.

The script enforces parity as well as formatting: if `scala-gradle` declares a different default `GatlingVersion` or `GatlingPicatinnyVersion` than `java-maven`, regeneration fails immediately rather than publishing a misleading table. The CI `versioning` job re-runs the script and fails if `README.md` changes, making drift impossible to merge.

## Why starter plugin settings fail fast

When JDBC or AMQP plugins are enabled, the generated protocol builders configure a `10 seconds` `connectionTimeout` (JDBC) and a `10 seconds` `replyTimeout` with `consumerThreadsCount` of `1` (AMQP). Production load tests typically need larger pools and tailored timeouts, so why start so conservatively?

First-time renders are almost always run locally or in a new CI environment before all infrastructure wiring is in place. A short timeout makes a missing PostgreSQL database or unreachable RabbitMQ broker fail within seconds with a clear error instead of hanging a developer's terminal or eating a CI timeout. Once connectivity works, teams tune the protocol builder directly in their generated project.

## Why the Kafka overlay still declares `packages.confluent.io`

From `gatling-kafka-plugin` `1.3.0`, the plugin resolves `kafka-clients` and `kafka-streams-scala` from Maven Central, and `KafkaStreamsVersion` pins `org.apache.kafka:kafka-streams` from Maven Central as well. Under those defaults, the Confluent repository is not required.

The repository declaration remains in the generated build files for two downstream cases: teams pinning `KafkaPluginVersion` below `1.3.0` (which transitively require Confluent-hosted artifacts), and teams adding Schema-Registry-backed Avro serialization (`io.confluent:kafka-avro-serializer` and `io.confluent:kafka-streams-avro-serde`). Keeping the repository entry behind `KafkaPluginEnabled` avoids polluting non-Kafka builds while sparing Kafka users from hunting down repository URLs later.

## Why `logback.xml` binds `org.galaxio.gatling.diagnostics` with Janino

Since `gatling-picatinny` `1.23.0`, the startup banner and JVM diagnostics are emitted through the SLF4J logger `org.galaxio.gatling.diagnostics` instead of `stdout`, and Picatinny ships no `logback.xml` of its own. Because generated projects set the root Logback level to `ERROR` by default to keep high-load runs quiet, omitting an explicit `INFO` logger binding for `org.galaxio.gatling.diagnostics` silently swallows the banner and diagnostics—even when `DiagnosticsEnabled=true`.

At the same time, `logback.xml` uses `<if>` blocks so `CONSOLE_LOGGING`, `FILE_LOGGING`, and `GRAYLOG_LOGGING` can be toggled without editing XML. Because Logback rejects nested `<if>` elements inside `<logger>` and prints internal status warnings when conditional blocks are evaluated, `logback.xml` registers `NopStatusListener`, splits the logger combinations into top-level `<if>` branches, and depends on `org.codehaus.janino:janino` so conditional evaluation works across sbt, Maven, and Gradle.

## Why pack releases are immutable tags

`galaxio-cli` resolves a pack's `version` field directly to a GitHub release tag `vX.Y.Z` and downloads that release archive. If a tag were ever moved or overwritten, pinned user builds would silently render different files under the same version string. Coupling `check-template-version-bump.sh` (which requires a `feat:` minor bump or `fix:` patch bump whenever template files change) with `.github/workflows/release.yml` (which rejects tags not matching `galaxio-pack.yaml` or not reachable from `main` or `release/*`) ensures every published pack archive maps one-to-one to an immutable version.

For exact input definitions and script rules, see [Template Inputs and Syntax Reference](../reference/inputs.md) and [Scripts, CI Workflows, and Versioning Reference](../reference/ci-and-scripts.md).
