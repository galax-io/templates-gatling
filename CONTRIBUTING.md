# Contributing to `templates-gatling`

Contributor workflow, local checks, and CI rules for modifying templates, scripts, or manifests in this repository. Process rules and Spec Kit governance live in [AGENTS.md](AGENTS.md) and [the repository constitution](.specify/memory/constitution.md).

## Prerequisites and hooks

- `galaxio` CLI, Java 17 or 21, `sbt` (for `scala-sbt`), Docker + Docker Compose, `shellcheck`, `shfmt` (`v3.14.1`), `actionlint`
- Install repository Git hooks once per clone:

```bash
bash scripts/install-hooks.sh
```

## Validate pack rendering locally

Point a temporary `GALAXIO_CONFIG` at your working copy so you do not alter your user config:

```bash
tmpdir="$(mktemp -d)"
mkdir -p "$tmpdir/registry"
cat > "$tmpdir/registry/galaxio-registry.yaml" <<YAML
apiVersion: galaxio.io/v1
kind: TemplateRegistry
packs:
  - name: gatling
    source: local:$(pwd)
YAML

export GALAXIO_CONFIG="$tmpdir/galaxio-config.yaml"
galaxio template configure --registry "local:$tmpdir/registry"
galaxio template validate local:.
galaxio template init gatling/scala-sbt -d "$tmpdir/scala-sbt" --values .github/template-smoke-values.yaml
```

## Smoke and plugin integration suites

Run the smoke suite for any modified template (`scala-sbt`, `scala-gradle`, `java-maven`, `java-gradle`, `kotlin-maven`, `kotlin-gradle`); it starts `wiremock/wiremock:3.10.0` on port `8080`, so ensure port `8080` is free:

```bash
bash .github/scripts/run-template-smoke.sh scala-sbt
```

For changes under `plugins/kafka/`, `plugins/jdbc/`, `plugins/amqp/`, or protocol builders, run the Docker Compose integration tests (`http-mock`, `postgres:16-alpine`, `rabbitmq:3-management-alpine`, `redpandadata/redpanda:v24.3.1`):

```bash
docker compose -f .github/integration/docker-compose.yml up -d --wait
bash .github/scripts/run-integration-test.sh kafka   # or jdbc, amqp
docker compose -f .github/integration/docker-compose.yml down -v
```

## Versioning, README generation, and CI gates

When changing files under any template directory:

1. Bump both top-level `version` and each modified `templates[].version` in [`galaxio-pack.yaml`](galaxio-pack.yaml) (`fix:` -> patch bump, `feat:` -> minor bump, verified by `.github/scripts/check-template-version-bump.sh`).
2. Update `.github/template-smoke-values.yaml` if default input versions changed.
3. Keep all four `<!-- compat-table-* -->` / `<!-- inputs-* -->` marker blocks in `README.md` in sync (every shared input must keep identical defaults across templates, and `GatlingGradlePluginVersion` must start with `<GatlingVersion>.`):

```bash
bash .github/scripts/update-readme-compat.sh
bash .github/scripts/check-template-version-bump_test.sh
bash scripts/check-speckit.sh
```

CI (`.github/workflows/ci.yml`, `format.yml`, `speckit.yml`) runs `shellcheck .github/scripts/*.sh`, `shfmt -i 2 -ci -d`, `actionlint`, `check-template-version-bump.sh`, `update-readme-compat.sh` diff check, `galaxio template validate local:.`, smoke suites, and plugin integration tests. Tag pushes `vX.Y.Z` run `.github/workflows/release.yml` against `galax-io/templates-gatling` using `cliff.toml`.
