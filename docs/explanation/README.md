# Explanation

Explanation pages step back from day-to-day commands to examine how `templates-gatling` is structured and why specific invariants exist across the pack.

## Architecture and design rationale

Read these pages to understand the boundary between template rendering and generated project execution, as well as the trade-offs baked into the manifests:

- [About the templates-gatling architecture](about-architecture.md) — System Context and Container views of `galaxio-cli`, `templates-gatling`, generated Gatling projects, and the Docker Compose verification stack.
- [About design decisions and pack invariants](design-decisions.md) — why `Package`/`PackagePath` and `Name`/`NameWord` remain separate inputs, why `README.md` tables are script-generated, why starter plugin timeouts fail fast, why `packages.confluent.io` stays declared for Kafka, and how `logback.xml` and immutable tags prevent silent regressions.

When you are ready to apply these concepts in practice, see [How-to Guides](../how-to/README.md) or [Templates and Pack Reference](../reference/templates.md).
