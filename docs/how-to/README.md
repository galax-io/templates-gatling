# How-to Guides

How-to guides provide direct, goal-oriented steps for engineers using `templates-gatling` to scaffold performance suites and for contributors maintaining the template pack.

## Scaffolding and configuring projects

Use these guides when adapting generated projects to your service coordinates, corporate mirrors, or messaging and database dependencies:

- [How to customize project identity and toolchain versions](customize-inputs.md) — set `Name`/`NameWord` and `Package`/`PackagePath`, pin JDK/Scala/Kotlin or build-tool versions, pass `--values` files, and override `simulation.conf` properties at run time.
- [How to test Kafka, PostgreSQL (JDBC), or RabbitMQ (AMQP) alongside HTTP](enable-plugins.md) — enable one or more plugin overlays, configure broker and database endpoints, add Schema Registry Avro dependencies, and tune starter timeouts.
- [How to troubleshoot render and compilation errors](troubleshoot-render-and-build.md) — resolve mismatched package layouts, invalid identifiers, mirror/plugin resolution failures, wrapper permission errors, and missing diagnostics output.

## Maintaining the template pack

Use this guide when modifying templates, manifests, or verification scripts in this repository:

- [How to verify template changes locally before opening a PR](verify-templates-locally.md) — validate `galaxio-pack.yaml`, run WireMock smoke checks, start the Docker Compose integration stack, refresh auto-generated `README.md` tables, and verify version bumps.

For full parameter lists and default values referenced in these guides, see the [Reference](../reference/README.md).
