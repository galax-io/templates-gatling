# templates-gatling Constitution

## Scope

`templates-gatling` is the `gatling` template pack that `galaxio-cli` renders with
`galaxio template init gatling/<template>`: six Gatling projects (`scala-sbt`, `scala-gradle`,
`java-gradle`, `java-maven`, `kotlin-gradle`, `kotlin-maven`), each with a base `files/` tree and
optional `plugins/kafka`, `plugins/jdbc` and `plugins/amqp` overlays. What it ships is not code
that runs here but projects that run on users' machines, so its invariants are about what a
render produces.

## Core Principles

### I. Template inputs are public API

- The `inputs:` of every `*/galaxio-template.yaml` are a user-facing contract: users pass them by
  `--set Key=Value` and `--values` files. An existing input MUST NOT be renamed or removed, and
  its meaning MUST NOT change (`AGENTS.md`, "Never").
- New behaviour MUST be added as a new input whose default keeps the previous render unchanged
  (for example `*PluginEnabled` defaults to `"false"`).
- The coupled pairs `Package`/`PackagePath` and `Name`/`NameWord` keep their documented
  semantics in `README.md`; a template MUST NOT derive one from the other in a way that changes
  existing renders.

Rationale: scripts, CI pipelines and values files of users depend on these names; a rename
breaks them silently at render time.

### II. Every template change is versioned

- A change to any file under a renderable template's `path` MUST bump the pack `version` and that
  template's `templates[].version` in `galaxio-pack.yaml`: `feat` -> minor, `fix` -> patch; a new
  renderable template starts at `0.1.0`.
- The commit subject of such a change MUST start with `feat` or `fix`, since
  `.github/scripts/check-template-version-bump.sh` decides the bump from it.
- A pack version MUST NOT be one that is already tagged (`v<version>`).

Rationale: `galaxio-cli` resolves the pack `version` to the release tag `v<version>` and
downloads that archive; an unbumped change is unreachable for users or overwrites what a pinned
version means.

### III. Six templates in parity

- Every template MUST declare the inputs shared by all six with the same defaults (Gatling,
  Picatinny, the three plugin versions, `PostgresDriverVersion`, `KafkaStreamsVersion`); an input
  specific to a language or build tool MUST have the same default in every template that declares
  it. `.github/scripts/update-readme-compat.sh` fails on divergence.
- Every template MUST ship the `kafka`, `jdbc` and `amqp` overlays under `plugins/<name>/`, wired
  in `files:` with `if: '{{ .<Name>PluginEnabled }}'`; plugin files MUST NOT appear in a render
  with the plugin disabled.
- A change of behaviour or default in one template MUST be made in all six, or the spec MUST say
  why one is excluded.

Rationale: users pick a template by language and build tool, not by feature set; the README and
compatibility table promise the same project in each.

### IV. Every template renders, compiles and runs (NON-NEGOTIABLE)

- Every behavior change is driven by a test that failed first, run via the verified commands in
  `.specify/memory/tdd-profile.md`: a test exists and has been observed failing, for the right
  reason, before the code that makes it pass; failure output is recorded in
  `specs/<feature>/tdd/cycle-log.md`.
- Test tasks are not optional: `tasks.md` places each behavior's test task before its
  implementation task, and the implementation task is not started until the test is red.
- Tests are never weakened, skipped, deleted, or filtered out to reach green. When a test
  and the code disagree, `spec.md` decides which is wrong.
- Every acceptance criterion in `spec.md` has at least one acceptance test that exercises the
  real entry point.
- Refactoring happens only on a green suite while keeping behavior tests intact.
- Test strength is verified, not assumed: mutation testing on the changed files where a
  mutation tool exists, and a deliberate-mutant spot check where it does not.
- Refactoring never changes a test in the same commit as a behavior change.
- A change MUST NOT be merged unless `galaxio template validate local:.` passes and the
  `template-smoke` job of every affected template passes: default, override and Kafka renders,
  placeholder checks, and the `Debug` simulation run against WireMock
  (`.github/scripts/run-template-smoke.sh`).
- A change to a plugin overlay MUST keep `integration-<plugin>` green
  (`.github/scripts/run-integration-test.sh`, services from `.github/integration/docker-compose.yml`).
- A new default version MUST be reflected in `.github/template-smoke-values.yaml` in the same
  change, and every version there MUST resolve from Maven Central.
- A change to a gate script (`check-template-version-bump.sh`, `check-speckit.sh`,
  `check-rules.sh`) MUST keep or extend its `_test.sh` suite.
- **Documentation-only comments:** Code comments MUST be used strictly for documentation
  attached to packages or declarations (public API docs, docstrings, generated or contract
  documentation) and mandatory tool directives (`// Deprecated:`, `//nolint:` with reason,
  `//go:`, `# shellcheck disable=`, action SHA version pins, or compiler-warning suppressions).
  Explanatory comments inside function, method, or test bodies — whether explaining what or
  why, or excusing hacks, workarounds, or unclear code — are FORBIDDEN: fix the underlying
  code or design so it is self-explanatory. Where code you change holds such a comment, remove
  it and rework the code it excuses.

Rationale: a broken template is only discovered when a user runs `init`; the smoke and
integration jobs are the only place the rendered projects are executed before release, and
test-first discipline with documentation-only comments keeps scripts, templates, and tests
trustworthy.

### V. Derived documentation is generated

- The `README.md` blocks between `<!-- compat-table-start -->`, `<!-- inputs-common-start -->`,
  `<!-- inputs-langtool-start -->`, `<!-- inputs-plugins-start -->` and their `-end` markers MUST
  be produced by `.github/scripts/update-readme-compat.sh` from `galaxio-pack.yaml` and the
  template manifests, never edited by hand.
- A change to a version or a shared default MUST regenerate them in the same change.

Rationale: the hand-maintained tables drifted from the manifests.

### VI. Releases are immutable tags of the pack and template versions

- A release is a tag on `main` or a `release/*` branch that names a version `galaxio-pack.yaml`
  holds: `vX.Y.Z` the pack `version`, `<template>/vX.Y.Z` that template's `templates[].version`
  (`.github/workflows/release.yml` refuses anything else).
- A template tag releases that template only: it MUST NOT move the pack version or be marked the
  latest release.
- A version bump merged into `main` is tagged by the release app
  (`.github/workflows/tag-versions.yml`); a patch tag on a release branch is pushed by the
  maintainer.
- There is one `release/X.Y.0` branch per minor; patches of a released minor reach it by
  cherry-pick.
- A released tag MUST NOT be deleted, moved or re-pointed; a correction is a new patch version.
- Release notes come from Conventional Commits through `cliff.toml`; commit subjects MUST be
  conventional so they are not filtered out.

Rationale: `galaxio-cli` users pin pack versions; a moved tag changes the projects a pinned
version renders.

### VII. Safe, resolvable defaults

- Default endpoints and credentials (`BaseUrl`, `DbUrl`, `DbUser`, `DbPassword`, `AmqpLogin`,
  `AmqpPassword`, `KafkaUrl` and the like) MUST stay local placeholders (`localhost`, `postgres`,
  `guest`); a template MUST NOT carry a real host, credential or token.
- Generated projects MUST resolve their dependencies from public repositories (Maven Central, plus
  `packages.confluent.io` where the Kafka overlay declares it) without private mirrors.
- Starter plugin settings MUST fail fast on missing infrastructure (JDBC `connectionTimeout` and
  AMQP `replyTimeout` of `10 seconds`, AMQP `consumerThreadsCount` of `1`) unless a spec changes
  them deliberately.

Rationale: rendered projects are copied into users' repositories and run on first try; a leaked or
hanging default spreads to every project made from the pack.

### VIII. Contracts with consumers and dependencies

- `galaxio-cli` renders the pack. The manifests use `apiVersion: galaxio.io/v1`, `kind:
  TemplatePack` / `Template` and `engine: go-template`. A manifest field or template syntax the
  CLI does not support MUST NOT be introduced before a released `galaxio-cli` supports it; CI
  builds the CLI at the tag pinned in `.github/galaxio-cli.version`, and a pull request of the
  version updates raises that pin to the latest release.
- `gatling-picatinny`, `gatling-kafka-plugin`, `gatling-jdbc-plugin`, `gatling-amqp-plugin` and
  `sbt-schema-registry-plugin` (`catalog-info.yaml` `dependsOn`) are consumed through the inputs
  `GatlingPicatinnyVersion`, `KafkaPluginEnabled`/`Version`, `JdbcPluginEnabled`/`Version`,
  `AmqpPluginEnabled`/`Version`. A default MUST point to a released version of that library, and a
  breaking change in one of them is adopted here as a versioned `feat` of the pack.
- The versions of `gatling-picatinny` and of the three plugins come from the commit of
  `demo-repository` whose canary is green, so a template ships only versions checked together. A
  broken version is held back in `renovate.json` by its exact number, with a reason and a task.
- Every template's `logback.xml` MUST bind the `org.galaxio.gatling.diagnostics` logger, which the
  Picatinny startup banner and diagnostics write to; the smoke run fails without it.
- `spec-kit-galaxio-bootstrap` supplies the Spec Kit kit under `.claude/skills`, `.agents/skills`
  and `.specify/` (except `.specify/memory/`), which MUST stay byte-identical to
  `.specify/speckit-kit.sha256` (`scripts/check-speckit.sh`) and is changed only through that
  template.
- A change to these relations MUST update `catalog-info.yaml` in the same change.

Rationale: users get their projects through these relations; a field, default or binding the other
side does not support breaks every render that uses it.

## Governance

- This constitution supersedes every other practice document in the repository; `AGENTS.md`
  MUST agree with it, and where the two conflict this document wins.
- It is changed by a pull request that the maintainer merges.
- Versioning: MAJOR — a principle is removed or redefined incompatibly; MINOR — a principle is
  added or materially expanded; PATCH — wording with no change of meaning.
- A plan's Constitution Check names only the principles the change touches. An exception to a
  principle MUST be recorded in the plan's Complexity Tracking with an owner and a removal date.

**Version**: 2.3.0 | **Ratified**: 2026-10-20 | **Last Amended**: 2026-12-27
