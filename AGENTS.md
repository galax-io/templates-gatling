# templates-gatling — Agent Guide

Gatling performance testing template pack for galaxio CLI (Go template engine, Gatling 3.13.x, Scala 2.13 / Java 17 / Kotlin 2.x). Six templates (scala-sbt, scala-gradle, java-gradle, java-maven, kotlin-gradle, kotlin-maven) — each ships a base simulation set plus optional kafka/jdbc/amqp plugin overlays. Prefer additive changes; template inputs are user-facing API.

CLI repo: https://github.com/galax-io/galaxio-cli (`cmd/galaxio/template.go` — how `init` resolves pack → renders `files/` → merges plugin overlays)

## Role

Principal Engineer: Gatling in Scala, Java and Kotlin, sbt, Maven and Gradle, galaxio template packs. The principles of this repository are in `.specify/memory/constitution.md`.

## Stack

Gatling 3.13.x with gatling-picatinny; Scala 2.13, Java 17, Kotlin 2.x; sbt, Maven and Gradle; templates rendered by the galaxio CLI's `go-template` engine; bash scripts under `.github/scripts/`; Docker Compose services (WireMock, Postgres, RabbitMQ, Redpanda) for integration.

## Commands

```bash
# hooks        scripts/install-hooks.sh once per clone (brew install lefthook shfmt); the hook runs lefthook.yml, CI checks the same
# test         rc=0; for t in scripts/*_test.sh .githooks/*_test.sh .github/scripts/*_test.sh; do bash "$t" || rc=1; done; [ "$rc" = 0 ]
# validate     galaxio template validate local:.
# versioning   bash .github/scripts/check-template-version-bump.sh      # compares with origin/main
# readme       bash .github/scripts/update-readme-compat.sh             # regenerates the README blocks

# Render: point a temporary registry at this copy (CONTRIBUTING.md, "Validate pack rendering locally"), then
galaxio template init gatling/scala-sbt -d <dir> --values .github/template-smoke-values.yaml --set KafkaPluginEnabled=true

# Smoke: render template, verify expected files, run Debug simulation vs WireMock (Docker + galaxio on PATH).
bash .github/scripts/run-template-smoke.sh scala-sbt   # any of the 6 template names

# Integration: render scala-sbt with plugin, compile, run Debug simulation vs real services.
# Services: WireMock + Postgres + RabbitMQ + Redpanda (docker-compose.yml in .github/integration/).
docker compose -f .github/integration/docker-compose.yml up -d --wait
bash .github/scripts/run-integration-test.sh kafka   # or: jdbc | amqp
docker compose -f .github/integration/docker-compose.yml down
```

A change is done when the tests above pass and the jobs of `lefthook.yml`, the formatters and linters, find nothing; run them by hand where the hook does not run. The `# release-check` lines are what the release checks besides: run one when the change touches what it checks.

## Structure

`galaxio-pack.yaml` -> the pack and template versions; `<template>/galaxio-template.yaml` -> inputs and `files:`; `<template>/files/` -> the base project; `<template>/plugins/{kafka,jdbc,amqp}/` -> overlays; `.github/scripts/` -> version-bump checker with its test, README generator, smoke and integration runners; `.github/integration/` -> services; `docs/`, `CONTRIBUTING.md` -> user and contributor docs.

## Architecture

`galaxio template init` resolves a pack version to the release tagged `v<version>`, renders a template's `files/` and merges the overlays its inputs enable. A change under a template's path bumps the pack version and each changed template's version; the versioning check reads the subject of the last commit, where `feat` means a minor bump and `fix` a patch.

## Test Model

The test rules are the constitution's Principle IV; this is how each layer runs.

| Layer | What it covers | Run |
|---|---|---|
| scripts | the version-bump checker, git hook and kit check, hermetic bash suites | the `# test` line |
| pack | the manifests | `galaxio template validate local:.` |
| smoke | each template rendered (default, override, Kafka), compiled, `Debug` run against WireMock (Docker) | `bash .github/scripts/run-template-smoke.sh <template>` |
| integration | plugin overlays against real Postgres, RabbitMQ and Redpanda (Docker) | `bash .github/scripts/run-integration-test.sh <plugin>` |

## Boundaries

**Always:** preserve backward compat for published public APIs and any downstream consumers. `galaxio-pack.yaml` and the template manifests = dependency truth, `.github/workflows/` = CI/release truth. Keep `.github/template-smoke-values.yaml` in step with new default versions.

**Ask first**, when the task or its spec does not already say so: a new or upgraded dependency, a breaking change of a published API or a serialized format, a change of how a release is built or published, a licence change, a new template or plugin overlay. Others depend on these, and a published version cannot be taken back. With no one to answer, leave that part undone and say so in the answer.

**Never:** rename or remove existing inputs; commit broken templates; use versions not on Maven Central in `template-smoke-values.yaml`; write explanatory comments inside function, method, or test bodies (comments are strictly for package/declaration documentation and mandatory tool directives); when changing code that holds such a comment, remove it and rework the code it excuses.

## Release

A tag is the release (BCKLG-1297), and the change that bumps a version in `galaxio-pack.yaml` makes it: when it reaches `main`, `.github/workflows/tag-versions.yml` runs `.github/scripts/tag-versions.sh`, which tags every version that is new or changed, and every one that has no tag yet and is above the tags of its template (a run that GitHub dropped from the queue owed it), `<template>/vX.Y.Z` for a template and `vX.Y.Z` for the pack, with the token of the release app. A tag pushed with the default token would start no workflow. A tag of a template does not move the version of the pack, and the tag of a version that exists is never moved or deleted.

A pushed tag starts `.github/workflows/release.yml`: it refuses a tag that is not on `main` or `release/*` or whose version differs from the one in `galaxio-pack.yaml`, and creates the GitHub Release, the latest one only for the newest pack tag; the notes come from git-cliff (`cliff.toml`), those of a template from its own directory since its previous tag. A patch is made on the release branch after a cherry-pick, and its tag is pushed by hand there.
