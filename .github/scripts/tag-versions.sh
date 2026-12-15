#!/usr/bin/env bash
#
# tag-versions.sh <before> <after> [--push] — the tags a merged change of galaxio-pack.yaml owes (BCKLG-1297).
#
# The version of a template or of the pack is the one in galaxio-pack.yaml; the tag says it is released. For each
# version that is new or changed between <before> and <after> the script names a tag, the template ones first:
#
#   <template>/vX.Y.Z   a template, e.g. scala-sbt/v0.4.2
#   vX.Y.Z              the pack, which the CLI downloads (`galaxio template init` takes the release v<version>)
#
# Without --push it only prints `tag <name>` for each. With --push it tags <after> and pushes each tag; a tag that
# exists, here or on origin, is skipped and never moved. <after> has to be on origin/main. Every version is
# checked before the first tag is made, so a bad manifest tags nothing.
#
# <before> that is not a commit here (the first push of a branch) or has no manifest: nothing is tagged; the
# whole manifest is not read as new.
# Exit: 0 done | 1 refused or failed | 2 wrong usage.
set -euo pipefail

push=false
args=()
for a in "$@"; do
  case "$a" in
    --push) push=true ;;
    *) args+=("$a") ;;
  esac
done
if [ "${#args[@]}" -ne 2 ]; then
  echo "usage: tag-versions.sh <before> <after> [--push]" >&2
  exit 2
fi
before="${args[0]}"
after="${args[1]}"

refuse() {
  echo "tag-versions: $*" >&2
  exit 1
}

# <revision> -> lines "pack <version>" and "<template> <version>" of its galaxio-pack.yaml
versions() {
  git show "$1:galaxio-pack.yaml" | awk '
    /^version:/ { print "pack", $2; next }
    /^  - name:/ { name = $3; next }
    /^    version:/ && name != "" { print name, $2; name = "" }'
}

git cat-file -e "${after}^{commit}" 2>/dev/null || refuse "$after is not a commit here"
if ! git cat-file -e "${before}^{commit}" 2>/dev/null || ! git cat-file -e "${before}:galaxio-pack.yaml" 2>/dev/null; then
  echo "tag-versions: no previous manifest at $before; nothing is tagged"
  exit 0
fi

old="$(versions "$before")"
new="$(versions "$after")"

templates=()
pack=""
while read -r name version; do
  [ -n "$name" ] || continue
  [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || refuse "$name: '$version' is not an X.Y.Z version"
  [ "$(awk -v n="$name" '$1 == n { print $2 }' <<<"$old")" = "$version" ] && continue
  if [ "$name" = pack ]; then
    pack="v$version"
  else
    templates+=("$name/v$version")
  fi
done <<<"$new"

tags=("${templates[@]+"${templates[@]}"}")
[ -z "$pack" ] || tags+=("$pack")

if "$push"; then
  git fetch -q origin main || refuse "cannot fetch origin/main"
  git merge-base --is-ancestor "$after" origin/main || refuse "$after is not on main; nothing is tagged"
fi

for t in "${tags[@]+"${tags[@]}"}"; do
  if git rev-parse -q --verify "refs/tags/$t" >/dev/null ||
    { "$push" && [ -n "$(git ls-remote --tags origin "refs/tags/$t")" ]; }; then
    echo "skip $t (exists)"
    continue
  fi
  echo "tag $t"
  if "$push"; then
    git tag "$t" "$after"
    git push -q origin "refs/tags/$t" || refuse "cannot push $t"
  fi
done
