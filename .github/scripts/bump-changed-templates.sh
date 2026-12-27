#!/usr/bin/env bash
#
# bump-changed-templates.sh patch|minor — raises the pack version and the version of every template whose
# galaxio-template.yaml differs from HEAD. Renovate runs it in the branch of an update (renovate.json), before
# update-readme-compat.sh, which writes the new versions into README.md.
#
# The versions are counted from HEAD, so a second run gives the same result. With no changed template it does nothing.

set -euo pipefail

level="${1:-}"
case "$level" in
  patch | minor) ;;
  *)
    echo "usage: bump-changed-templates.sh patch|minor" >&2
    exit 2
    ;;
esac

cd "$(git rev-parse --show-toplevel)"
changed="$(git diff --name-only HEAD -- '*/galaxio-template.yaml' | sed 's#/galaxio-template\.yaml$##')"
[ -n "$changed" ] || exit 0

raised="$(mktemp)"
trap 'rm -f "$raised"' EXIT
git show HEAD:galaxio-pack.yaml | awk -v changed="$(tr '\n' ' ' <<<"$changed")" -v level="$level" '
  function up(version, part) {
    split(version, part, ".")
    return level == "minor" ? part[1] "." part[2] + 1 ".0" : part[1] "." part[2] "." part[3] + 1
  }
  function flush(i) {
    for (i = 1; i <= held; i++) {
      if (hit && line[i] ~ /^ *version:/) sub(/[0-9][0-9.]*$/, up(version), line[i])
      print line[i]
    }
    held = hit = 0
  }
  BEGIN { count = split(changed, path, " "); for (i = 1; i <= count; i++) touched[path[i]] = 1 }
  /^version:/ { sub(/[0-9][0-9.]*$/, up($2)) }
  $1 == "-" && $2 == "name:" { flush(); inside = 1 }
  !inside { print; next }
  { line[++held] = $0 }
  $1 == "version:" { version = $2 }
  $1 == "path:" && ($2 in touched) { hit = 1 }
  END { flush() }
' >"$raised"
cat "$raised" >galaxio-pack.yaml
