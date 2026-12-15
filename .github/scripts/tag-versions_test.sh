#!/usr/bin/env bash
# tag-versions_test.sh — tests for .github/scripts/tag-versions.sh (BCKLG-1297). Hermetic: real git against
# a local bare repository; no network, no credentials.
set -uo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
script="${repo_root}/.github/scripts/tag-versions.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

pass=0
fail=0
ok() {
  printf '  PASS %s\n' "$1"
  pass=$((pass + 1))
}
bad() {
  printf '  FAIL %s\n     %s\n' "$1" "${2:-}" >&2
  fail=$((fail + 1))
}
check() { # a check passes only when the script exists: a negative assertion proves nothing without it
  if [ -f "$script" ] && [ "$2" -eq 0 ]; then ok "$1"; else bad "$1" "${3:-}"; fi
}

manifest() { # <pack version> <scala-sbt version> <java-maven version> [extra template version]
  cat <<YAML
apiVersion: galaxio.io/v1
kind: TemplatePack
name: gatling
version: $1
description: Test templates
templates:
  - name: scala-sbt
    version: $2
    path: scala-sbt
    description: Scala template
  - name: java-maven
    version: $3
    path: java-maven
    description: Java template
YAML
  [ -z "${4:-}" ] || printf '  - name: kotlin-gradle\n    version: %s\n    path: kotlin-gradle\n    description: Kotlin template\n' "$4"
}

n=0
new_repo() { # sets $work (a clone, on main) and $origin (its bare remote); base commit = $base
  n=$((n + 1))
  origin="$tmp/origin$n.git"
  work="$tmp/work$n"
  git init -q --bare -b main "$origin"
  git init -q -b main "$work"
  git -C "$work" config user.name "Test User"
  git -C "$work" config user.email "test@example.com"
  git -C "$work" remote add origin "$origin"
  manifest 0.6.0 0.1.1 0.1.0 >"$work/galaxio-pack.yaml"
  git -C "$work" add . && git -C "$work" commit -q -m "feat: base pack"
  git -C "$work" push -q origin main
  base="$(git -C "$work" rev-parse HEAD)"
}
change() { # <message>: commit the manifest on stdin as the next revision on main and push it
  cat >"$work/galaxio-pack.yaml"
  git -C "$work" commit -q -am "$1" >/dev/null || true
  git -C "$work" push -q origin main
  head="$(git -C "$work" rev-parse HEAD)"
}
run() { # sets $out and $rc
  out="$(cd "$work" && bash "$script" "$@" 2>&1)"
  rc=$?
}
has_tag() { git -C "$work" rev-parse -q --verify "refs/tags/$1" >/dev/null; }
remote_has_tag() { git -C "$origin" rev-parse -q --verify "refs/tags/$1" >/dev/null; }

echo "tag-versions.sh"

new_repo
change "fix: scala-sbt" < <(manifest 0.6.1 0.1.2 0.1.0)
run "$base" "$head"
check "a template and the pack that changed are named, and only they" "$([ "$rc" -eq 0 ] && grep -qx 'tag scala-sbt/v0.1.2' <<<"$out" && grep -qx 'tag v0.6.1' <<<"$out" && ! grep -q 'java-maven' <<<"$out" && echo 0 || echo 1)" "rc=$rc out=$out"
check "the template comes before the pack" "$([ "$(grep -n '^tag ' <<<"$out" | head -1 | cut -d: -f2-)" = 'tag scala-sbt/v0.1.2' ] && echo 0 || echo 1)" "$out"
check "without --push nothing is tagged" "$(! has_tag scala-sbt/v0.1.2 && ! has_tag v0.6.1 && echo 0 || echo 1)" "$out"

run "$base" "$head" --push
check "--push tags the commit, here and on the remote" "$([ "$rc" -eq 0 ] && [ "$(git -C "$work" rev-parse 'scala-sbt/v0.1.2^{commit}')" = "$head" ] && [ "$(git -C "$work" rev-parse 'v0.6.1^{commit}')" = "$head" ] && remote_has_tag scala-sbt/v0.1.2 && remote_has_tag v0.6.1 && echo 0 || echo 1)" "rc=$rc out=$out"
run "$base" "$head" --push
check "a tag that exists is skipped and nothing is pushed twice" "$([ "$rc" -eq 0 ] && grep -qx 'skip v0.6.1 (exists)' <<<"$out" && echo 0 || echo 1)" "rc=$rc out=$out"

new_repo
change "feat: pack only" < <(manifest 0.7.0 0.1.1 0.1.0)
run "$base" "$head"
check "a pack whose templates did not change gets the pack tag only" "$([ "$rc" -eq 0 ] && [ "$(grep -c '^tag ' <<<"$out")" -eq 1 ] && grep -qx 'tag v0.7.0' <<<"$out" && echo 0 || echo 1)" "rc=$rc out=$out"

new_repo
change "feat: a new template" < <(manifest 0.7.0 0.1.1 0.1.0 0.1.0)
run "$base" "$head"
check "a template that is new is tagged" "$([ "$rc" -eq 0 ] && grep -qx 'tag kotlin-gradle/v0.1.0' <<<"$out" && echo 0 || echo 1)" "rc=$rc out=$out"

new_repo
change "docs: nothing changes in the versions" < <(manifest 0.6.0 0.1.1 0.1.0)
run "$base" "$head" --push
check "an unchanged manifest tags nothing" "$([ "$rc" -eq 0 ] && ! grep -q '^tag ' <<<"$out" && echo 0 || echo 1)" "rc=$rc out=$out"

new_repo
run "0000000000000000000000000000000000000000" "$base" --push
check "no previous revision: nothing is tagged, the whole manifest is not read as new" "$([ "$rc" -eq 0 ] && ! has_tag v0.6.0 && ! has_tag scala-sbt/v0.1.1 && echo 0 || echo 1)" "rc=$rc out=$out"

new_repo
change "fix: a bad version" < <(manifest 0.6 0.1.2 0.1.0)
run "$base" "$head" --push
check "a version that is not X.Y.Z is refused and nothing is tagged" "$([ "$rc" -eq 1 ] && ! has_tag v0.6 && ! has_tag scala-sbt/v0.1.2 && echo 0 || echo 1)" "rc=$rc out=$out"

new_repo
git -C "$work" checkout -q -b topic
change "fix: on a branch, not on main" < <(manifest 0.6.1 0.1.2 0.1.0)
git -C "$work" push -q origin :refs/heads/topic 2>/dev/null || true
run "$base" "$head" --push
check "--push refuses a commit that is not on main" "$([ "$rc" -eq 1 ] && ! has_tag v0.6.1 && ! remote_has_tag v0.6.1 && echo 0 || echo 1)" "rc=$rc out=$out"

# A run that GitHub dropped from the queue (one pending run is kept, the others are cancelled) owed its tags; the
# next run pays them, as long as the version has no tag and is above every tag its template has.
new_repo
git -C "$work" tag v0.6.0 "$base"
git -C "$work" tag scala-sbt/v0.1.1 "$base"
git -C "$work" tag java-maven/v0.1.0 "$base"
git -C "$work" push -q origin --tags
change "fix: scala-sbt, its run was cancelled" < <(manifest 0.6.1 0.1.2 0.1.0)
dropped="$head"
change "fix: java-maven" < <(manifest 0.6.2 0.1.2 0.1.1)
run "$dropped" "$head" --push
check "a version whose run was dropped is tagged by the next run" "$([ "$rc" -eq 0 ] && grep -qx 'tag scala-sbt/v0.1.2' <<<"$out" && grep -qx 'tag java-maven/v0.1.1' <<<"$out" && grep -qx 'tag v0.6.2' <<<"$out" && remote_has_tag scala-sbt/v0.1.2 && echo 0 || echo 1)" "rc=$rc out=$out"
check "the pack version of the dropped run is not tagged on its own: only the version of main is" "$(! has_tag v0.6.1 && echo 0 || echo 1)" "$out"

new_repo
git -C "$work" tag scala-sbt/v0.1.3 "$base"
git -C "$work" push -q origin --tags
change "docs: the manifest holds a version below the tags" < <(manifest 0.6.0 0.1.1 0.1.0)
run "$base" "$head" --push
check "a version below the tags of its template is not caught up" "$([ "$rc" -eq 0 ] && ! has_tag scala-sbt/v0.1.1 && echo 0 || echo 1)" "rc=$rc out=$out"

new_repo
run "$base"
check "wrong usage is refused" "$([ "$rc" -eq 2 ] && echo 0 || echo 1)" "rc=$rc out=$out"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
