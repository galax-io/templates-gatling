# Scripts, CI Workflows, and Versioning Reference

This page describes the automation scripts, Git hooks, CI jobs, and release rules defined in this repository.

## Repository scripts

### `.github/scripts/update-readme-compat.sh`

Regenerates the four auto-generated sections in `README.md` from `galaxio-pack.yaml` and all six `*/galaxio-template.yaml` manifests.

| Sentinel block in `README.md` | Source data |
| --- | --- |
| `<!-- compat-table-start -->` .. `<!-- compat-table-end -->` | `version` and `templates[].version` in `galaxio-pack.yaml`, `GatlingVersion`, `GatlingPicatinnyVersion` |
| `<!-- inputs-common-start -->` .. `<!-- inputs-common-end -->` | `Name`, `NameWord`, `Package`, `PackagePath`, `GatlingVersion`, `GatlingPicatinnyVersion`, `BaseUrl`, `Intensity` |
| `<!-- inputs-langtool-start -->` .. `<!-- inputs-langtool-end -->` | `ScalaVersion`, `JavaVersion`, `KotlinVersion`, `SbtVersion`, `MavenVersion`, `GradleWrapperVersion`, `SbtGatlingVersion`, `SbtScalafmtVersion`, `GatlingMavenPluginVersion`, `GatlingGradlePluginVersion` |
| `<!-- inputs-plugins-start -->` .. `<!-- inputs-plugins-end -->` | `KafkaPluginVersion`, `JdbcPluginVersion`, `AmqpPluginVersion`, `PostgresDriverVersion`, `KafkaStreamsVersion` |

Validation rules enforced by the script:
- All four sentinel pairs must exist exactly once in `README.md`.
- Every shared input listed above must have identical defaults across all templates that declare it.
- `GatlingGradlePluginVersion` must start with `<GatlingVersion>.`.

### `.github/scripts/check-template-version-bump.sh`

Compares `HEAD` against `BASE` (default `origin/main`) for changes under any renderable template directory.

| Commit subject prefix (`git log -1 --pretty=%s`) | Required bump for `galaxio-pack.yaml` `version` and changed `templates[].version` |
| --- | --- |
| `feat:` or `feat(<scope>):` | Minor bump (`new.minor > old.minor` with equal major) |
| `fix:` or `fix(<scope>):` | Patch bump (`new.patch > old.patch` with equal major and minor) |
| Any other prefix when template files changed | Any changed valid `X.Y.Z` version (fails if unchanged or not valid semver) |
| Newly renderable template | `templates[].version` must start at `0.1.0` |

Also fails if tag `v<version>` already exists in git. Self-test suite: `.github/scripts/check-template-version-bump_test.sh`.

### `.github/scripts/run-template-smoke.sh`

- **Signature:** `bash .github/scripts/run-template-smoke.sh <template>`
- **Accepted `<template>` values:** `scala-sbt`, `scala-gradle`, `java-maven`, `java-gradle`, `kotlin-maven`, `kotlin-gradle`.
- **Dependencies:** `galaxio`, `docker`, `curl`, and the template's build tool (`sbt` or JDK for `./mvnw` / `./gradlew`).
- **Checks performed:**
  1. Configures a temporary local registry pointing at the repo and renders default, override (`Name`/`NameWord`), and (if `plugins/kafka` exists) `KafkaPluginEnabled=true` projects using `.github/template-smoke-values.yaml`.
  2. Verifies expected files, `Utility.banner(` calls in `Stability` and `MaxPerformance`, and `name="org.galaxio.gatling.diagnostics"` in `logback.xml`.
  3. Starts `wiremock/wiremock:3.10.0` on port `8080` with a catch-all `200 {}` stub and executes the `Debug` simulation.
  4. Asserts `max heap` appears in output (confirming live `Utility.diagnostics()` delivery) and no Logback config status noise (`IfNestedWithinSecondPhaseElement`, `|-WARN in `, `|-INFO in `) appears.
  5. Verifies `KafkaActions` and `KafkaScenario` are present in the Kafka render, absent in the default render, and compile cleanly.

### `.github/scripts/run-integration-test.sh`

- **Signature:** `bash .github/scripts/run-integration-test.sh <plugin>`
- **Accepted `<plugin>` values:** `jdbc`, `amqp`, `kafka`.
- **Template rendered:** always `scala-sbt` with `.github/template-smoke-values.yaml` and `<Plugin>PluginEnabled=true`.
- **Services expected (`.github/integration/docker-compose.yml`):**
  - `http-mock` (`wiremock/wiremock:3.10.0` on port `8080`)
  - `postgres` (`postgres:16-alpine` on port `5432`, password `postgres`)
  - `rabbitmq` (`rabbitmq:3-management-alpine` on ports `5672` and `15672`)
  - `redpanda` (`redpandadata/redpanda:v24.3.1` on port `9092`)
- **Post-run assertions:**
  - `jdbc`: table `mytable` exists in PostgreSQL.
  - `amqp`: queue `integration_test_queue` message count is `> 0`.
  - `kafka`: consumes at least one message from topic `integration_test_topic`.

### `scripts/check-speckit.sh` and `scripts/install-hooks.sh`

- `scripts/check-speckit.sh`: verifies `.claude/skills/speckit-*`, `.agents/skills/speckit-*`, and `.specify/` (excluding `.specify/memory/`, `.specify/feature.json`, and CLI runtime state) match `.specify/speckit-kit.sha256`. Self-test suite: `scripts/check-speckit_test.sh`.
- `scripts/install-hooks.sh`: sets `git config core.hooksPath .githooks` and ensures `.githooks/*` are executable.
- `.githooks/pre-commit`: runs `lefthook` (`lefthook.yml`, which runs `shfmt -i 2 -ci -w` on staged `*.sh` files).
- `.githooks/post-checkout`: propagates untracked `AGENTS.md`/`CLAUDE.md` or warns when a new worktree lags behind `origin/main` on those files. Self-test suite: `.githooks/post-checkout_test.sh`.

## GitHub Actions workflows

### CI (`.github/workflows/ci.yml`)

Triggered on `pull_request`, `push` to `main` and `release/**`, `workflow_dispatch`, and daily `schedule` (`0 3 * * *`).

| Job | Trigger / Condition | Action |
| --- | --- | --- |
| `changes` | Always | Computes template matrix from changed paths (`galaxio-pack.yaml` selects all 6 templates; non-PR runs select all 6). |
| `lint` | Always | Runs `shellcheck .github/scripts/*.sh` and `actionlint`. |
| `versioning` | Always | Runs `check-template-version-bump_test.sh`, `check-template-version-bump.sh` (on PR), and verifies `update-readme-compat.sh` produces no diff on `README.md`. |
| `build-galaxio` | Always | Checks out `galax-io/galaxio-cli` at tag `v0.10.5` and builds `galaxio`. |
| `pack-validate` | Needs `build-galaxio`, `lint`, `versioning` | Runs `galaxio template validate local:.`. |
| `template-smoke` | When `has_templates == 'true'` | Runs `.github/scripts/run-template-smoke.sh <template>` for each selected template on Java 21. |
| `integration` | When `has_templates == 'true'` | Starts `.github/integration/docker-compose.yml` and runs `.github/scripts/run-integration-test.sh` for `jdbc`, `amqp`, and `kafka`. |

### Format (`.github/workflows/format.yml`)

Triggered on `pull_request`, `push` to `main`, and `workflow_dispatch`. Checks tracked `*.sh` files (excluding `.specify`, `.claude/skills`, and `.agents/skills`) with `shfmt -i 2 -ci -d` (`v3.14.1`).

### Spec Kit (`.github/workflows/speckit.yml`)

Triggered on `pull_request` (`opened`, `synchronize`, `reopened`, `ready_for_review`). Runs `bash scripts/check-speckit.sh`.

### Release (`.github/workflows/release.yml`)

Triggered on tag push matching `v[0-9]+.[0-9]+.[0-9]+`.

1. Verifies the tag commit belongs to `origin/main` or `origin/release/*`.
2. Verifies `<tag without v>` equals `version:` in `galaxio-pack.yaml`.
3. Generates release notes from Conventional Commits using `cliff.toml` (`git-cliff`) and creates a GitHub Release.

For step-by-step instructions on running local smoke and integration checks, see [Verify Templates Locally](../how-to/verify-templates-locally.md).
