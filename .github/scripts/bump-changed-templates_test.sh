#!/usr/bin/env bash
#
# bump-changed-templates_test.sh — tests for bump-changed-templates.sh.
#
# Each case is a git repository of its own with a pack of three templates. The last cases commit the result and ask
# check-template-version-bump.sh, the check of CI, whether it takes it. Hermetic: no network.

set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

pass=0
fail=0
ok() {
  printf '  ✓ %s\n' "$1"
  pass=$((pass + 1))
}
bad() {
  printf '  ✗ %s\n     %s\n' "$1" "$2"
  fail=$((fail + 1))
}

# pack <name>: a repository with pack 0.16.9 and templates sbt 0.4.9, maven 0.9.5, gradle 1.2.3, whose path has another name
pack() {
  repo="$tmp/$1"
  git init -q -b main "$repo"
  mkdir "$repo"/{sbt,maven,gradle-dir}
  for t in sbt maven gradle-dir; do printf 'inputs:\n  LibVersion:\n    default: 1.0.0\n' >"$repo/$t/galaxio-template.yaml"; done
  cat >"$repo/galaxio-pack.yaml" <<'YAML'
apiVersion: galaxio.io/v1
kind: TemplatePack
name: gatling
version: 0.16.9
description: Templates, version 1
templates:
  - name: sbt
    version: 0.4.9
    path: sbt
  - name: maven
    version: 0.9.5
    path: maven
  - name: gradle
    version: 1.2.3
    path: gradle-dir
YAML
  git -C "$repo" add .
  git -C "$repo" commit -q -m "feat: base"
}
change() { for t in "$@"; do sed -i.bak 's/1\.0\.0/1.1.0/' "$repo/$t/galaxio-template.yaml" && rm "$repo/$t/galaxio-template.yaml.bak"; done; }
bump() { (cd "$repo" && bash "$here/bump-changed-templates.sh" "$@" 2>&1); }
versions() { awk '$1 == "version:" { printf "%s%s", sep, $2; sep = " " }' "$repo/galaxio-pack.yaml"; }

# check <name> <level> <expected versions> <changed template>...
check() {
  local name="$1" level="$2" want="$3" out got
  shift 3
  pack "${name//[^a-z0-9]/-}"
  change "$@"
  if ! out="$(bump "$level")"; then
    bad "$name" "$out"
    return
  fi
  got="$(versions)"
  if [ "$got" = "$want" ]; then ok "$name"; else bad "$name" "$got, not $want"; fi
}

check "patch raises the pack and the changed template, over a digit" patch "0.16.10 0.4.10 0.9.5 1.2.3" sbt
check "minor raises the minor and resets the patch, over a digit" minor "0.17.0 0.4.9 0.10.0 1.2.3" maven
check "every changed template is raised" patch "0.16.10 0.4.10 0.9.6 1.2.4" sbt maven gradle-dir
check "a template is found by its path, not its name" patch "0.16.10 0.4.9 0.9.5 1.2.4" gradle-dir
check "no changed template leaves the file as it is" patch "0.16.9 0.4.9 0.9.5 1.2.3"

pack twice
change sbt
if ! out="$(bump patch && bump patch)"; then
  bad "a second run ends well" "$out"
fi
if [ "$(versions)" = "0.16.10 0.4.10 0.9.5 1.2.3" ]; then ok "a second run raises nothing more"; else bad "a second run raises nothing more" "$(versions)"; fi

pack other-lines
change sbt
out="$(bump patch)" || bad "the run on one template ends well" "$out"
if [ "$(git -C "$repo" diff --numstat -- galaxio-pack.yaml | cut -f1,2)" = $'2\t2' ]; then
  ok "only the lines of the versions change"
else
  bad "only the lines of the versions change" "$(git -C "$repo" diff -- galaxio-pack.yaml)"
fi
if ! git -C "$repo" status --porcelain --untracked-files=all | grep -q '^??'; then
  ok "no file is left behind"
else
  bad "no file is left behind" "$(git -C "$repo" status --porcelain)"
fi

for level in "" major; do
  pack "level-$level"
  change sbt
  if out="$(bump ${level:+"$level"})"; then
    bad "the level '$level' is refused" "it was taken: $out"
  elif [ "$(versions)" != "0.16.9 0.4.9 0.9.5 1.2.3" ]; then
    bad "the level '$level' is refused" "the file changed: $(versions)"
  elif ! grep -q 'patch|minor' <<<"$out"; then
    bad "the level '$level' is refused" "no usage in: $out"
  else
    ok "the level '$level' is refused"
  fi
done

for kind in "patch fix" "minor feat"; do
  read -r level type <<<"$kind"
  pack "ci-$level"
  git -C "$repo" switch -q -c update
  change sbt maven
  out="$(bump "$level")" || bad "$level before the check of CI ends well" "$out"
  git -C "$repo" commit -q -am "$type(deps): update internal versions"
  if out="$(cd "$repo" && SKIP_FETCH=1 BASE=main bash "$here/check-template-version-bump.sh" 2>&1)"; then
    ok "CI takes $level for $type"
  else
    bad "CI takes $level for $type" "$out"
  fi
done

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
