---
detected_at: 1d9cdb5
ecosystems: [bash]
default: bash
stacks:
  bash:
    cwd: .
    runner: bash
    single: null
    file: bash {file}
    suite: bash .github/scripts/check-template-version-bump_test.sh && bash .githooks/post-checkout_test.sh && bash scripts/check-speckit_test.sh
    watch: null
    coverage: null
    mutation: null
    acceptance: null
    property: null
    approval: null
    contract: null
    test_glob: "**/*_test.sh"
    exemplar:
      unit: .github/scripts/check-template-version-bump_test.sh
      acceptance: null
    helpers: []
verified: [file, suite]
suite_baseline: green
suite_seconds: 7
---

# TDD Stack Profile

## Conventions to match

- Test files live alongside the scripts they verify under `.github/scripts/*_test.sh`, `.githooks/*_test.sh`, and `scripts/*_test.sh`.
- Every suite is hermetic: temporary git repositories are created under `mktemp -d` and cleaned up via `trap ... RETURN` or `EXIT`, with no network calls or external services.
- Assertions and fixture builders are inline per test file (`assert_success` / `assert_failure_contains` / `create_repo` in `.github/scripts/check-template-version-bump_test.sh`; `ok` / `bad` / `check` in `.githooks/post-checkout_test.sh` and `scripts/check-speckit_test.sh`). There are no shared helper files.
- When testing `.github/scripts/check-template-version-bump.sh`, set `SKIP_FETCH=1 BASE=main` so git diffs against the fixture's local `main` branch.
- Unit exemplar to imitate: `.github/scripts/check-template-version-bump_test.sh`.

## Notes and constraints

- `single` is `null` because standalone bash `*_test.sh` scripts do not support per-test filtering by `{name}`; passing a nonexistent name still runs all cases and exits `0`. The TDD loop must run whole test files (`bash {file}`).
- Full hermetic suite ran in 7 seconds (8 + 16 + 25 = 49 assertions passing), so per-cycle full runs are fast and practical.
- `watch`, `coverage`, `mutation`, `property`, `approval`, and `contract` are `null`: no bash coverage, mutation, property-based, snapshot, or contract test tools are configured. Deliberate-mutant spot checks substitute for mutation testing.
- `acceptance` is `null`: `.github/scripts/run-template-smoke.sh <template>` (renders templates, checks placeholders/logback diagnostics, starts `wiremock/wiremock:3.10.0` in Docker, and compiles/runs `Debug` via `sbt`/`gradle`/`mvnw` against Maven Central) and `.github/scripts/run-integration-test.sh <plugin>` (runs against `.github/integration/docker-compose.yml` Postgres/RabbitMQ/Redpanda) are CI acceptance/integration runners that depend on Docker containers and external artifact resolution and were not executed here.
- Additional local validators verified green: `galaxio template validate local:.`, `bash .github/scripts/update-readme-compat.sh` (`README.md` clean), `shellcheck .github/scripts/*.sh`, `shfmt -i 2 -ci -d` on `*.sh` (excluding `.specify`, `.claude/skills`, `.agents/skills`), and `bash scripts/check-speckit.sh`. `actionlint` is not installed locally and runs in CI.
