#!/usr/bin/env bash
#
# update-readme-compat_test.sh — tests for update-readme-compat.sh.
#
# Each case runs the script in a copy of the files it reads, with a PATH that has no python3: Renovate runs it in an image
# without one (BCKLG-1657). Hermetic: no network.

set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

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

mkdir "$tmp/bin"
printf '#!/bin/sh\necho "python3: not in this image" >&2\nexit 127\n' >"$tmp/bin/python3"
chmod +x "$tmp/bin/python3"

copy() {
  repo="$tmp/$1"
  mkdir -p "$repo/.github/scripts"
  cp "$root/README.md" "$root/galaxio-pack.yaml" "$repo/"
  cp "$root/.github/scripts/update-readme-compat.sh" "$repo/.github/scripts/"
  for manifest in "$root"/*/galaxio-template.yaml; do
    mkdir "$repo/$(basename "$(dirname "$manifest")")"
    cp "$manifest" "$repo/$(basename "$(dirname "$manifest")")/"
  done
}
update() { PATH="$tmp/bin:$PATH" bash "$repo/.github/scripts/update-readme-compat.sh" 2>&1; }
edit() { sed "$1" "$2" >"$2.new" && mv "$2.new" "$2"; }

copy same
if out="$(update)" && cmp -s "$root/README.md" "$repo/README.md"; then
  ok "the README of today stays as it is, byte for byte"
else
  bad "the README of today stays as it is, byte for byte" "$out $(diff "$root/README.md" "$repo/README.md" | head -5)"
fi

copy raised
for manifest in "$repo"/*/galaxio-template.yaml; do edit '/^  *KafkaPluginVersion:/,/default:/s/default: .*/default: 9.8.7/' "$manifest"; done
edit 's/^version: .*/version: 7.7.7/' "$repo/galaxio-pack.yaml"
out="$(update)" || bad "the script ends well with new versions" "$out"
# shellcheck disable=SC2016 # the backquotes are of Markdown
if grep -qF '| Kafka | `KafkaPluginEnabled` | `KafkaPluginVersion` | `9.8.7` |' "$repo/README.md" && grep -qF '7.7.7' "$repo/README.md"; then
  ok "new versions reach the tables without python3"
else
  bad "new versions reach the tables without python3" "$out"
fi
outside() { awk '/<!-- [a-z-]*-start -->/ { skip = 1 } !skip { print } /<!-- [a-z-]*-end -->/ { skip = 0 }' "$1"; }
if [ "$(outside "$root/README.md")" = "$(outside "$repo/README.md")" ]; then
  ok "the text outside the tables is not touched"
else
  bad "the text outside the tables is not touched" "$(diff <(outside "$root/README.md") <(outside "$repo/README.md") | head -5)"
fi

# refused <name> <sed on README.md> <part of the message>
refused() {
  copy "${1//[^a-z0-9]/-}"
  edit "$2" "$repo/README.md"
  cp "$repo/README.md" "$repo/before.md"
  if out="$(update)"; then
    bad "$1" "it was taken"
  elif ! grep -qF -- "$3" <<<"$out"; then
    bad "$1" "no '$3' in: $out"
  elif ! cmp -s "$repo/before.md" "$repo/README.md"; then
    bad "$1" "README.md changed"
  else
    ok "$1"
  fi
}
refused "a start mark is missing" '/<!-- inputs-common-start -->/d' inputs-common
refused "an end mark is missing" '/<!-- inputs-plugins-end -->/d' inputs-plugins
refused "the marks of a block are swapped" \
  's/inputs-plugins-start/@@/;s/inputs-plugins-end/inputs-plugins-start/;s/@@/inputs-plugins-end/' inputs-plugins
refused "a block starts inside another" \
  '/<!-- inputs-common-end -->/d;s/^<!-- inputs-langtool-start -->$/&\
<!-- inputs-common-end -->/' inputs-common
refused "a mark is there twice on one line" 's/^<!-- compat-table-end -->$/& &/' compat-table
refused "a mark is there twice" 's/^<!-- compat-table-start -->$/&\
&/' compat-table

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
