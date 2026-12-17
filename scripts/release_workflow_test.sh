#!/usr/bin/env bash
# release_workflow_test.sh — what the tag and release workflows promise (BCKLG-1297): a merged version bump is
# tagged by the release app, a pushed tag publishes, a module tag publishes that module only.
# shellcheck disable=SC2016 # the patterns hold the text of a workflow, `${{ }}` and `$VAR` as written there
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TAG="$ROOT/.github/workflows/tag-versions.yml"
RELEASE="$ROOT/.github/workflows/release.yml"
CI="$ROOT/.github/workflows/ci.yml"

pass=0
fail=0
check() {
  local description=$1
  shift
  if "$@"; then
    printf '  PASS %s\n' "$description"
    pass=$((pass + 1))
  else
    printf '  FAIL %s\n' "$description" >&2
    fail=$((fail + 1))
  fi
}
contains() { [ -f "$1" ] && grep -Eq -- "$2" "$1"; }
lacks() { [ -f "$1" ] && ! grep -Eq -- "$2" "$1"; }

check 'the tag workflow exists' test -f "$TAG"
check 'it starts on a push to main' contains "$TAG" '^    branches: \[main\]$'
check 'it starts only when the manifest changes' contains "$TAG" '^    paths: \[galaxio-pack\.yaml\]$'
check 'one tagging run at a time' contains "$TAG" '^  group: tag-versions$'
check 'a waiting run is not dropped by a newer one: each tags the versions of its own change' contains "$TAG" '^  queue: max$'
check 'the default token only reads' contains "$TAG" '^  contents: read$'
check 'the token of the release app comes from a pinned action' contains "$TAG" 'uses: actions/create-github-app-token@[0-9a-f]{40} '
check 'the client id and the key are the organization ones' contains "$TAG" 'client-id: .*vars\.RELEASE_APP_CLIENT_ID'
check 'the key is a secret' contains "$TAG" 'secrets\.RELEASE_APP_PRIVATE_KEY'
check 'the app token may write contents and nothing else' contains "$TAG" '^          permission-contents: write$'
check 'the token is limited to this repository' contains "$TAG" 'repositories: \$\{\{ github\.event\.repository\.name \}\}'
check 'the pushed commit is checked out, with its history' contains "$TAG" 'ref: \$\{\{ github\.sha \}\}'
check 'the tags are pushed with the app token, which starts the release workflow' contains "$TAG" 'token: \$\{\{ steps\.app\.outputs\.token \}\}'
check 'the tested script tags what changed since the previous revision' contains "$TAG" 'tag-versions\.sh" "\$BEFORE" "\$SHA" --push'
check 'nothing here runs a step of a pull request' lacks "$TAG" 'pull_request'

check 'a pushed pack tag starts the release' contains "$RELEASE" "^      - 'v\\[0-9\\]\\+\\.\\[0-9\\]\\+\\.\\[0-9\\]\\+'$"
check 'a pushed template tag starts the release' contains "$RELEASE" "^      - '\\*/v\\[0-9\\]\\+\\.\\[0-9\\]\\+\\.\\[0-9\\]\\+'$"
check 'a template tag is checked against the version of that template' contains "$RELEASE" 'templates\[\]|name: \$module|module'
check 'the job reads pull requests, which git-cliff asks the API for' contains "$RELEASE" '^  pull-requests: read$'
check 'git-cliff asks the API with the token of the run' contains "$RELEASE" 'GITHUB_TOKEN: \$\{\{ github\.token \}\}'
check 'the notes are not made offline' lacks "$RELEASE" '[-][-]offline'
check 'the notes of a template are those of its own directory' contains "$RELEASE" -- '--include-path'
check 'the notes of a template start at its own previous tag' contains "$RELEASE" '--tag-pattern'
check 'git-cliff is pinned and checksum-verified' contains "$RELEASE" 'GIT_CLIFF_SHA512'
check 'a release is titled by its tag' contains "$RELEASE" '^          name: '
check 'CI runs the tagging suite' contains "$CI" 'tag-versions_test\.sh'
check 'CI runs the workflow suite' contains "$CI" 'release_workflow_test\.sh'

# The step that writes the notes, run as it is written in the workflow: a glob of --include-path must reach git-cliff
# as it is, not as the files of the workspace that it matches.
notes_step() { awk '/- name: Generate release notes/ { on = 1; next } on && /^      - name:/ { exit } on && /run: \|/ { run = 1; next } on && run { sub(/^          /, ""); print }' "$RELEASE"; }
glob_dir=$(mktemp -d)
trap 'rm -rf "$glob_dir"' EXIT
mkdir -p "$glob_dir/bin" "$glob_dir/work/scala-sbt/files" "$glob_dir/work/scala-sbt/plugins" "$glob_dir/tmp"
cat >"$glob_dir/bin/git-cliff" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$@" >"$GLOB_ARGS"
while [ $# -gt 0 ]; do
  [ "$1" != -o ] || echo notes >"$2"
  shift
done
STUB
chmod +x "$glob_dir/bin/git-cliff"
notes_step >"$glob_dir/step.sh"
check 'the step that writes the notes is found in the workflow' test -s "$glob_dir/step.sh"
(cd "$glob_dir/work" && PATH="$glob_dir/bin:$PATH" GLOB_ARGS="$glob_dir/args" RUNNER_TEMP="$glob_dir/tmp" GITHUB_REF_NAME=scala-sbt/v0.4.2 GITHUB_REPOSITORY=galax-io/templates-gatling CLIFF_ARGS='--config cliff.toml --strip header --tag-pattern ^scala-sbt/v[0-9] --include-path scala-sbt/**' bash "$glob_dir/step.sh" >/dev/null 2>&1)
check 'a glob of --include-path reaches git-cliff as written, not as the files it matches' grep -qxF 'scala-sbt/**' "$glob_dir/args"

# The two steps that decide what a tag releases, run as written in the workflow against a repository with a remote:
# the notes of a tag whose commit changed only the manifest, and which release is the latest.
step_of() { # <step name> -> the script of that step, unindented
  awk -v n="- name: $1" 'index($0, n) { on = 1; next } on && /^      - name:/ { exit } on && /run: \|/ { run = 1; next } on && run { sub(/^          /, ""); print }' "$RELEASE"
}
e2e="$glob_dir/e2e"
mkdir -p "$e2e/tmp"
step_of 'Validate tag source branch and manifest version' >"$e2e/prep.sh"
step_of 'Generate release notes' >"$e2e/notes.sh"
git init -q --bare -b main "$e2e/origin.git"
git init -q -b main "$e2e/work"
(
  cd "$e2e/work"
  git config user.name tester && git config user.email t@example.com
  git remote add origin "$e2e/origin.git"
  # [remote.github] is the last section of the file: the steps run here with no network, so the copy has none.
  sed '/^\[remote\.github\]/,$d' "$ROOT/cliff.toml" >cliff.toml
  mkdir -p scala-sbt
  manifest() { printf 'version: %s\ntemplates:\n  - name: scala-sbt\n    version: %s\n    path: scala-sbt\n' "$1" "$2"; }
  manifest 0.6.0 0.4.0 >galaxio-pack.yaml
  echo a >scala-sbt/a && git add -A && git commit -q -m 'feat: template' && git tag v0.6.0 && git tag scala-sbt/v0.4.0
  manifest 0.6.1 0.4.1 >galaxio-pack.yaml
  git commit -q -am 'chore: bump the manifest only' && git tag v0.6.1 && git tag scala-sbt/v0.4.1
  echo c >c && git add -A && git commit -q -m 'fix: pack, a candidate' && git tag v0.6.2-rc1
  manifest 0.6.2 0.4.1 >galaxio-pack.yaml
  git commit -q -am 'fix: pack' && git tag v0.6.2
  git push -q origin main --tags
)
release_of() { # <tag> -> runs both steps at that tag; sets $e2e_rc, leaves the notes in $e2e/tmp/notes.md and the outputs in $e2e/out
  rm -f "$e2e/out" "$e2e/tmp/notes.md"
  : >"$e2e/out"
  e2e_rc=0
  (
    cd "$e2e/work" && git checkout -q "$1" &&
      env GITHUB_REF_NAME="$1" GITHUB_OUTPUT="$e2e/out" RUNNER_TEMP="$e2e/tmp" bash "$e2e/prep.sh" >/dev/null 2>&1 &&
      env GITHUB_REF_NAME="$1" GITHUB_REPOSITORY=galax-io/templates-gatling RUNNER_TEMP="$e2e/tmp" CLIFF_ARGS="$(sed -n 's/^cliff_args=//p' "$e2e/out")" bash "$e2e/notes.sh" >/dev/null 2>&1
  ) || e2e_rc=$?
}
if command -v git-cliff >/dev/null 2>&1; then
  release_of scala-sbt/v0.4.1
  check 'the notes of a template tag whose commit changed only the manifest are written' test "$e2e_rc" -eq 0 -a -s "$e2e/tmp/notes.md"
  notes_say() { [ "$e2e_rc" -eq 0 ] && grep -qi -- "$1" "$e2e/tmp/notes.md"; }
  notes_not() { [ "$e2e_rc" -eq 0 ] && ! grep -qi -- "$1" "$e2e/tmp/notes.md"; }
  # a tag run again, with newer tags in the repository, gets its own notes: --latest would take the newest by date
  release_of v0.6.1
  check 'the notes of a pack tag below a newer one name that tag' notes_say '^# gatling template pack 0\.6\.1$'
  check 'the notes of that pack tag are those of the commits since the pack tag before it' notes_say 'bump the manifest only'
  check 'the notes of that pack tag do not hold the commits of the newer one' notes_not '^- pack'
  check 'the link of a pack tag starts at the pack tag before it' notes_say 'compare/v0\.6\.0\.\.\.v0\.6\.1'
  release_of scala-sbt/v0.4.1
  check 'the notes name no task of the backlog' notes_not 'BCKLG\|galaxio-sdlc-backlog'
  check 'the notes have the heading of GitHub: what changed' notes_say "^## What's Changed$"
  check 'the notes of a template tag name the template and its version' notes_say '^# scala-sbt 0\.4\.1$'
  check 'the link of a template tag starts at the tag before it of the same template' notes_say 'compare/scala-sbt/v0\.4\.0\.\.\.scala-sbt/v0\.4\.1'
  release_of scala-sbt/v0.4.0
  check 'the notes of the first tag of a template name it' notes_say '^# scala-sbt 0\.4\.0$'
  check 'the notes of the first tag of a template have no link to a diff' notes_not 'compare/'
else
  printf '  SKIP the notes of a manifest-only template tag (git-cliff is not installed)\n'
fi
release_of v0.6.2
check 'the newest pack tag is the latest release, though a candidate sorts after it' grep -qx 'latest=true' "$e2e/out"
if command -v git-cliff >/dev/null 2>&1; then
  check 'the link of the newest pack tag starts at the release before it, not at a candidate' notes_say 'compare/v0\.6\.1\.\.\.v0\.6\.2'
fi
release_of v0.6.1
check 'a pack tag below a newer one is not the latest release' grep -qx 'latest=false' "$e2e/out"
release_of scala-sbt/v0.4.1
check 'a template tag is never the latest release' grep -qx 'latest=false' "$e2e/out"

printf '%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
