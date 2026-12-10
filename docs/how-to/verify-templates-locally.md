# How to verify template changes locally before opening a PR

If you modify a template, manifest, or script in this repository, run the same pack validation, smoke tests, integration tests, and versioning checks that CI enforces before pushing.

## Prerequisites

Install the tools required for the checks you plan to run:

- `galaxio` CLI on `PATH`
- Java JDK (17 or 21), plus `sbt` if verifying `scala-sbt`
- Docker and Docker Compose (for WireMock in smoke tests and Postgres/RabbitMQ/Redpanda in integration tests)
- `shellcheck` and `shfmt` / `lefthook` if editing scripts or hooks

Optionally install the repository Git hooks once per clone or worktree:

```bash
bash scripts/install-hooks.sh
```

## Validate the pack manifest and render a template

Point a temporary local registry at your working copy so you do not alter your user-level `galaxio` configuration:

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
```

To inspect a rendered project manually, run `galaxio template init` with `.github/template-smoke-values.yaml`:

```bash
galaxio template init gatling/scala-sbt \
  --destination "$tmpdir/scala-sbt" \
  --values .github/template-smoke-values.yaml
```

## Run the template smoke suite

Run the smoke script for each template you changed (for example `scala-sbt`, `scala-gradle`, `java-maven`, `java-gradle`, `kotlin-maven`, `kotlin-gradle`):

```bash
bash .github/scripts/run-template-smoke.sh scala-sbt
```

The script starts WireMock on port `8080`, verifies default, override, and Kafka-enabled renders, executes `Debug`, and checks Logback diagnostics output. Ensure nothing else is listening on port `8080` before running it.

## Run plugin integration tests

If you changed a plugin overlay (`plugins/kafka/`, `plugins/jdbc/`, or `plugins/amqp/`) or protocol builder, start the integration Docker Compose stack and run each plugin test:

```bash
docker compose -f .github/integration/docker-compose.yml up -d --wait

bash .github/scripts/run-integration-test.sh kafka
bash .github/scripts/run-integration-test.sh jdbc
bash .github/scripts/run-integration-test.sh amqp

docker compose -f .github/integration/docker-compose.yml down -v
```

## Update versions and derived README tables

If you modified any file under a renderable template directory:

1. Bump both the top-level `version` and each changed template's `templates[].version` in `galaxio-pack.yaml` (patch bump for `fix:` commits, minor bump for `feat:` commits).
2. If you changed any default version in `*/galaxio-template.yaml`, update `.github/template-smoke-values.yaml` to match.
3. Regenerate the auto-generated `README.md` tables:

   ```bash
   bash .github/scripts/update-readme-compat.sh
   ```

4. Run the script self-tests and Spec Kit check:

   ```bash
   bash .github/scripts/check-template-version-bump_test.sh
   bash scripts/check-speckit.sh
   ```

For exact script parameters, CI job mappings, and release tag validation rules, see [Scripts, CI Workflows, and Versioning Reference](../reference/ci-and-scripts.md).
