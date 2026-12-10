# Reference

The reference section provides concise, factual specifications of the `gatling` template pack, its six templates, every template input, and the repository's CI and verification scripts.

## Pack, templates, and inputs

Consult these pages when looking up manifest fields, generated file paths, build commands, or input defaults:

- [Templates and Pack Reference](templates.md) — `galaxio-pack.yaml` metadata, template versions, generated directory layouts for sbt, Maven, and Gradle, simulation profiles (`Debug`, `Stability`, `MaxPerformance`), and resource files.
- [Template Inputs and Syntax Reference](inputs.md) — every input across all six `galaxio-template.yaml` manifests, Go `text/template` overlay conditions, starter plugin protocol constants, and `logback.xml` runtime properties.

## Repository automation and CI

Consult this page when checking how scripts, Git hooks, and GitHub Actions validate and release the pack:

- [Scripts, CI Workflows, and Versioning Reference](ci-and-scripts.md) — sentinel blocks in `README.md`, `check-template-version-bump.sh` policy rules, `run-template-smoke.sh`, `run-integration-test.sh`, `check-speckit.sh`, and CI/release workflows.

For task-oriented procedures built on these references, see [How-to Guides](../how-to/README.md).
