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
(cd "$glob_dir/work" && PATH="$glob_dir/bin:$PATH" GLOB_ARGS="$glob_dir/args" RUNNER_TEMP="$glob_dir/tmp" GITHUB_REF_NAME=scala-sbt/v0.4.2 CLIFF_ARGS='--offline --config cliff.toml --latest --strip header --tag-pattern ^scala-sbt/v[0-9] --include-path scala-sbt/**' bash "$glob_dir/step.sh" >/dev/null 2>&1)
check 'a glob of --include-path reaches git-cliff as written, not as the files it matches' grep -qxF 'scala-sbt/**' "$glob_dir/args"

printf '%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
