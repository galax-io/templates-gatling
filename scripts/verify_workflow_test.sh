#!/usr/bin/env bash
# verify_workflow_test.sh — contract of the job `verify` of .github/workflows/ci.yml, the one check of CI that main
# requires. The jobs of a matrix change their names and some are skipped, so none of them can be required itself.
# Hermetic: the verdict is run as it stands in the workflow, with results given by the test.
# shellcheck disable=SC2016 # the pattern holds the text of a workflow, `${{ }}` as written there
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
workflow="$root/.github/workflows/ci.yml"

pass=0
fail=0
check() { # <name> <0 when it holds> [details]
  if [ "$2" -eq 0 ]; then
    printf '  PASS %s\n' "$1"
    pass=$((pass + 1))
  else
    printf '  FAIL %s\n     %s\n' "$1" "${3:-}" >&2
    fail=$((fail + 1))
  fi
}

job="$(awk '/^  verify:$/ {on=1; next} on && /^  [a-z]/ {exit} on' "$workflow")"
verdict="$(awk '/^        run: \|$/ {on=1; next} on {sub(/^          /, ""); print}' <<<"$job")"
jobs="$(awk '/^jobs:$/ {on=1; next} on && /^  [a-z][a-z-]*:$/ {gsub(/[ :]/, ""); print}' "$workflow" | grep -vx verify | sort)"
needs="$(awk '/^    needs:$/ {on=1; next} on && /^      - / {print $2; next} on {exit}' <<<"$job" | sort)"

judge() { # <result>...: the exit code of the verdict for jobs with these results
  local results="{}" result n=0
  for result in "$@"; do
    n=$((n + 1))
    results="$(jq -c --arg job "job$n" --arg result "$result" '.[$job] = {result: $result}' <<<"$results")"
  done
  [ -n "$verdict" ] || return 99
  NEEDS="$results" bash -c "$verdict" >/dev/null 2>&1
}
passes() { judge "$@" && echo 0 || echo 1; }
refuses() {
  judge "$@"
  [ $? -eq 1 ] && echo 0 || echo 1
}

echo "ci.yml: verify"
check "it waits for every other job of the workflow" "$([ -n "$needs" ] && [ "$needs" = "$jobs" ] && echo 0 || echo 1)" "jobs: ${jobs//$'\n'/ } needs: ${needs//$'\n'/ }"
check "it runs whatever the others did" "$(grep -qx '    if: always()' <<<"$job" && echo 0 || echo 1)"
check "it has no name of its own: the required check is verify" "$([ -n "$job" ] && ! grep -q '^    name:' <<<"$job" && echo 0 || echo 1)"
check "it reads the results of the jobs" "$(grep -qF 'NEEDS: ${{ toJSON(needs) }}' <<<"$job" && echo 0 || echo 1)"
check "all green passes" "$(passes success success)"
check "a job skipped for its scope passes" "$(passes success skipped)"
check "a failed job is refused" "$(refuses success failure skipped)"
check "a cancelled job is refused" "$(refuses success cancelled)"
check "an unknown result is refused" "$(refuses success '')"
check "no results at all are refused" "$(refuses)"

printf '%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
