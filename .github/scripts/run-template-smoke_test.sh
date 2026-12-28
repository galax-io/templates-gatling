#!/usr/bin/env bash
# run-template-smoke_test.sh — tests for the verdict of .github/scripts/run-template-smoke.sh and for the
# dependency caches of its CI job. Hermetic: stub galaxio, docker, curl and Maven wrapper; no network.
set -uo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
script="${repo_root}/.github/scripts/run-template-smoke.sh"
workflow="${repo_root}/.github/workflows/ci.yml"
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
check() { # <name> <0 when it holds> [details]
  if [ "$2" -eq 0 ]; then ok "$1"; else bad "$1" "${3:-}"; fi
}
holds() { "$@" >/dev/null 2>&1 && echo 0 || echo 1; }
lacks() { "$@" >/dev/null 2>&1 && echo 1 || echo 0; }

mkdir -p "$tmp/bin"
printf '#!/usr/bin/env bash\nexit 0\n' >"$tmp/bin/docker"
cp "$tmp/bin/docker" "$tmp/bin/curl"

# The stub galaxio renders the few files the smoke script looks for in a java-maven or a scala-sbt project. The
# build of java-maven is the wrapper it renders, the build of scala-sbt the stub sbt: both print $BASE_LOG and exit
# with $BASE_RC, or $KAFKA_LOG and $KAFKA_RC in the Kafka render. $IGNORED names an input that the scala-sbt template
# does not read, $DEFAULT_REQUESTS its default of DebugRequests, $FAILED_CHECK what its Debug asks of failed requests.
cat >"$tmp/bin/galaxio" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
[ "$2" = init ] || exit 0
word=ordersapi
kind=BASE
template="${3#gatling/}"
scenario=HttpScenario
requests="${DEFAULT_REQUESTS:-1}"
example=true
while [ "$#" -gt 0 ]; do
  case "$1" in
    "${IGNORED:-none}="*) ;;
    --destination) dir="$2" ;;
    NameWord=*) word="${1#NameWord=}" ;;
    KafkaPluginEnabled=true) kind=KAFKA ;;
    ScenarioObject=*) scenario="${1#ScenarioObject=}" ;;
    DebugRequests=*) requests="${1#DebugRequests=}" ;;
    HttpExampleEnabled=*) example="${1#HttpExampleEnabled=}" ;;
  esac
  shift
done
case "$template" in
  java-maven) ext=java name=orders-api-java-maven ;;
  scala-sbt) ext=scala name=orders-api-set ;;
esac
src="$dir/src/test/$ext/org/example/performance/$word"
mkdir -p "$src/cases" "$src/scenarios" "$dir/src/test/resources" "$dir/project"
echo "orders-api $name org.example.performance Utility.banner( $scenario().inject( successfulRequests.count.gte($requests) ${FAILED_CHECK:-failedRequests.count.lte(0)}" |
  tee "$src/Debug.$ext" "$src/Stability.$ext" >"$src/MaxPerformance.$ext"
echo '<logger name="org.galaxio.gatling.diagnostics"/>' >"$dir/src/test/resources/logback.xml"
echo "<picatinny.version>${PICATINNY}</picatinny.version> gatling-kafka-plugin" >"$dir/pom.xml"
echo "\"gatling-picatinny\" % \"${PICATINNY}\" gatling-kafka-plugin" >"$dir/project/Dependencies.scala"
touch "$dir/build.sbt"
if [ "$example" = true ]; then touch "$src/cases/HttpActions.$ext" "$src/scenarios/HttpScenario.$ext"; fi
if [ "$kind" = KAFKA ]; then touch "$src/cases/KafkaActions.$ext" "$src/scenarios/KafkaScenario.$ext"; fi
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$%s_LOG"\nexit "$%s_RC"\n' "$kind" "$kind" >"$dir/mvnw"
STUB
cat >"$tmp/bin/sbt" <<'STUB'
#!/usr/bin/env bash
exec bash ./mvnw
STUB
chmod +x "$tmp"/bin/*

PICATINNY="$(awk -F': ' '$1 == "GatlingPicatinnyVersion" { print $2 }' "${repo_root}/.github/template-smoke-values.yaml")"
export PICATINNY

smoke() { # <base log> <base rc> <kafka log> <kafka rc> [<template>]; sets $out and $rc
  out="$(PATH="$tmp/bin:$PATH" GITHUB_WORKSPACE="$repo_root" RUNNER_TEMP="$(mktemp -d "$tmp/run.XXXX")" GITHUB_STEP_SUMMARY="" \
  BASE_LOG="$1" BASE_RC="$2" KAFKA_LOG="$3" KAFKA_RC="$4" bash "$script" "${5:-java-maven}" 2>&1)"
  rc=$?
}

download='wget: Failed to fetch https://repo.maven.apache.org/maven2/org/apache/maven/apache-maven/3.9.16/apache-maven-3.9.16-bin.zip'
throttled="> Could not GET 'https://repo.maven.apache.org/maven2/a/a-1.jar'. Received status code 429 from server: Too Many Requests"
missing='> Could not find kafka-clients-3.9.2.jar (org.apache.kafka:kafka-clients:3.9.2).'

echo "run-template-smoke.sh"

smoke 'max heap' 0 'compiled' 0
check "a template that builds passes" "$rc" "rc=$rc out=$out"
check "a template that builds reports no failure" "$(lacks grep -q 'FAIL' <<<"$out")" "$out"

smoke "$download" 1 'compiled' 0
check "a failed download fails the check" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)" "rc=$rc"
check "a failed download is named as one" "$(holds grep -q 'FAIL: java-maven base build: a download failed' <<<"$out")" "$out"
check "a failed download is not blamed on the diagnostics" "$(lacks grep -q 'emitted no diagnostics' <<<"$out")" "$out"

for log in "$throttled" "$missing"; do
  smoke 'max heap' 0 "$log" 1
  check "a failed download of the Kafka render is named: ${log:0:30}" "$([ "$rc" -eq 1 ] && grep -q 'FAIL: java-maven Kafka build: a download failed' <<<"$out" && echo 0 || echo 1)" "rc=$rc out=$out"
done

smoke "$download" 1 'cannot find symbol' 1
check "a download failure of one build does not hide a compile error of the other" "$(holds grep -q 'FAIL: java-maven Kafka build: the build failed' <<<"$out")" "$out"

smoke 'cannot find symbol' 1 'compiled' 0
check "a compile error is not called a download" "$([ "$rc" -eq 1 ] && grep -q 'FAIL: java-maven base build: the build failed' <<<"$out" && ! grep -q 'a download failed' <<<"$out" && echo 0 || echo 1)" "rc=$rc out=$out"

smoke 'a run without the block' 0 'compiled' 0
check "a build that passes without diagnostics still fails" "$([ "$rc" -eq 1 ] && grep -q 'emitted no diagnostics' <<<"$out" && echo 0 || echo 1)" "rc=$rc out=$out"

smoke 'max heap' 0 'compiled' 0 scala-sbt
check "a scala-sbt template that runs the given scenario passes" "$rc" "rc=$rc out=$out"

for input in ScenarioObject DebugRequests HttpExampleEnabled; do
  IGNORED="$input" smoke 'max heap' 0 'compiled' 0 scala-sbt
  check "a scala-sbt template that ignores $input fails" "$([ "$rc" -eq 1 ] && grep -q "FAIL: scala-sbt ignores $input" <<<"$out" && echo 0 || echo 1)" "rc=$rc out=$out"
done

FAILED_CHECK=none smoke 'max heap' 0 'compiled' 0 scala-sbt
check "a scala-sbt template whose Debug passes with failed requests fails" "$([ "$rc" -eq 1 ] && grep -q 'FAIL: scala-sbt lets Debug pass with failed requests' <<<"$out" && echo 0 || echo 1)" "rc=$rc out=$out"

DEFAULT_REQUESTS=0 smoke 'max heap' 0 'compiled' 0 scala-sbt
check "a scala-sbt template with another default project fails" "$([ "$rc" -eq 1 ] && grep -q 'FAIL: scala-sbt changed the project of its defaults' <<<"$out" && echo 0 || echo 1)" "rc=$rc out=$out"

echo "ci.yml"

step() { awk -v name="      - name: $1" '$0 == name { on = 1; print; next } on && /^      - / { exit } on' "$workflow"; }
line() { grep -nF "      - name: $1" "$workflow" | head -1 | cut -d: -f1; }

check "the Maven cache holds the Maven that the wrapper downloads" "$(holds grep -qF '/.m2/wrapper' <<<"$(step 'Cache Maven repository')")"
check "Gradle does not clean the restored cache" "$(holds grep -qF 'cleanup = Cleanup.DISABLED' <<<"$(step 'Keep every file of the Gradle cache')")"
check "the cleanup is off before the first build" "$([ "$(line 'Keep every file of the Gradle cache')" -lt "$(line 'Run template smoke test')" ] 2>/dev/null && echo 0 || echo 1)"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
