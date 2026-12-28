#!/usr/bin/env bash
set -euo pipefail

# The lines of a build log that say a file could not be fetched: a refusal (429, 5xx, a timeout) or an absent file.
download_failure='Could not (GET|HEAD) |Could not download |Could not find .+\.(jar|pom) \(|Could not (find|transfer) artifact |Failed to fetch https?://|[Ee]rror downloading |download error: '

# report_build_failure <build> <log>: says why a build failed. A failed download proves nothing about the code of the
# template, so it is named apart from a build that ran and failed. Both fail the check.
report_build_failure() {
  local build="$1" log="$2"
  if grep -qE "${download_failure}" "${log}"; then
    echo "FAIL: ${template} ${build} build: a download failed, so the template was not checked." >&2
    grep -m 5 -E "${download_failure}" "${log}" >&2
    echo "      If the address opens, run the job again; if it does not, the version in the template is wrong." >&2
  else
    echo "FAIL: ${template} ${build} build: the build failed, see its output above." >&2
  fi
}

# require_diagnostics <log>: the behavioural half of the logback binding guard. The render sets
# DiagnosticsEnabled=true, so Utility.diagnostics() of the Debug simulation must reach the console. A logger that is
# present but off (level="OFF") or unwired (no appender-ref) passes the check of the file and is caught only here.
# It says something only about a build that passed.
require_diagnostics() {
  grep -qF 'max heap' "$1" && return
  echo "FAIL: ${template} ran with picatinny diagnostics enabled but emitted no diagnostics" >&2
  echo "      block — the org.galaxio.gatling.diagnostics binding is present but not live." >&2
  return 1
}

# require_scenario_inputs <source directory>: a render with ScenarioObject=OrdersScenario, DebugRequests=4 and
# HttpExampleEnabled=false must run that scenario in every simulation, ask Debug for four requests and no failed one,
# and hold no example.
# galaxio generate --init passes the three inputs.
require_scenario_inputs() {
  local simulation
  for simulation in Debug Stability MaxPerformance; do
    if ! grep -qF 'OrdersScenario().inject(' "$1/${simulation}.scala" || grep -qF 'HttpScenario' "$1/${simulation}.scala"; then
      echo "FAIL: ${template} ignores ScenarioObject: ${simulation}.scala does not run OrdersScenario." >&2
      return 1
    fi
  done
  if ! grep -qF 'successfulRequests.count.gte(4)' "$1/Debug.scala"; then
    echo "FAIL: ${template} ignores DebugRequests: Debug.scala does not ask for 4 successful requests." >&2
    return 1
  fi
  if ! grep -qF 'failedRequests.count.lte(0)' "$1/Debug.scala"; then
    echo "FAIL: ${template} lets Debug pass with failed requests: Debug.scala does not ask for none." >&2
    return 1
  fi
  if [[ -e "$1/cases/HttpActions.scala" || -e "$1/scenarios/HttpScenario.scala" ]]; then
    echo "FAIL: ${template} ignores HttpExampleEnabled: the example is in the project." >&2
    return 1
  fi
}

# require_default_project <default render> <render>: the second render names the defaults of the three inputs, so both
# must be the same project.
require_default_project() {
  diff -r "$1" "$2" >&2 && return
  echo "FAIL: ${template} changed the project of its defaults: see the difference above." >&2
  return 1
}

template="${1:?template name is required}"

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
workspace_root="${GITHUB_WORKSPACE:-${repo_root}}"
runner_temp="${RUNNER_TEMP:-$(mktemp -d)}"
values_file="${workspace_root}/.github/template-smoke-values.yaml"
registry_root="${runner_temp}/registry"
config_file="${runner_temp}/galaxio-config.yaml"
render_root="${runner_temp}/rendered/${template}"
default_dir="${render_root}/default"
override_dir="${render_root}/override"
scenario_dir="${render_root}/scenario"
default_scenario_dir="${render_root}/default-scenario"
kafka_dir="${render_root}/kafka"
compile_log="${render_root}/compile.log"
kafka_log="${render_root}/kafka-compile.log"
start_time="$(date +%s)"

expected_picatinny_version="$(awk -F': ' '$1 == "GatlingPicatinnyVersion" { print $2 }' "${values_file}")"
smoke_package="$(awk -F': ' '$1 == "Package" { print $2 }' "${values_file}")"
smoke_name_word="$(awk -F': ' '$1 == "NameWord" { print $2 }' "${values_file}")"
debug_simulation="${smoke_package}.${smoke_name_word}.Debug"

case "${template}" in
  scala-sbt)
    build_tool="sbt"
    source_root="src/test/scala"
    logback_file="src/test/resources/logback.xml"
    debug_file="${source_root}/org/example/performance/ordersapi/Debug.scala"
    override_debug_file="${source_root}/org/example/performance/ordersapiset/Debug.scala"
    stability_file="${source_root}/org/example/performance/ordersapi/Stability.scala"
    max_performance_file="${source_root}/org/example/performance/ordersapi/MaxPerformance.scala"
    build_file="build.sbt"
    picatinny_file="project/Dependencies.scala"
    picatinny_needle="gatling-picatinny\" % \"${expected_picatinny_version}\""
    wrapper_file=""
    compile_cmd="sbt -batch \"Gatling/testOnly ${debug_simulation}\""
    override_name="orders-api-set"
    override_name_word="ordersapiset"
    ;;
  scala-gradle)
    build_tool="gradle"
    source_root="src/gatling/scala"
    logback_file="src/gatling/resources/logback.xml"
    debug_file="${source_root}/org/example/performance/ordersapi/Debug.scala"
    override_debug_file="${source_root}/org/example/performance/ordersapigradle/Debug.scala"
    stability_file="${source_root}/org/example/performance/ordersapi/Stability.scala"
    max_performance_file="${source_root}/org/example/performance/ordersapi/MaxPerformance.scala"
    build_file="build.gradle"
    picatinny_file="build.gradle"
    picatinny_needle="gatling-picatinny_2.13:${expected_picatinny_version}"
    wrapper_file="gradlew"
    compile_cmd="./gradlew --no-daemon gatlingRun --simulation=${debug_simulation}"
    override_name="orders-api-gradle"
    override_name_word="ordersapigradle"
    ;;
  java-maven)
    build_tool="maven"
    source_root="src/test/java"
    logback_file="src/test/resources/logback.xml"
    debug_file="${source_root}/org/example/performance/ordersapi/Debug.java"
    override_debug_file="${source_root}/org/example/performance/ordersapijavamaven/Debug.java"
    stability_file="${source_root}/org/example/performance/ordersapi/Stability.java"
    max_performance_file="${source_root}/org/example/performance/ordersapi/MaxPerformance.java"
    build_file="pom.xml"
    picatinny_file="pom.xml"
    picatinny_needle="<picatinny.version>${expected_picatinny_version}</picatinny.version>"
    wrapper_file="mvnw"
    compile_cmd="./mvnw -q gatling:test -Dgatling.simulationClass=${debug_simulation}"
    override_name="orders-api-java-maven"
    override_name_word="ordersapijavamaven"
    ;;
  kotlin-maven)
    build_tool="maven"
    source_root="src/test/kotlin"
    logback_file="src/test/resources/logback.xml"
    debug_file="${source_root}/org/example/performance/ordersapi/Debug.kt"
    override_debug_file="${source_root}/org/example/performance/ordersapikotlinmaven/Debug.kt"
    stability_file="${source_root}/org/example/performance/ordersapi/Stability.kt"
    max_performance_file="${source_root}/org/example/performance/ordersapi/MaxPerformance.kt"
    build_file="pom.xml"
    picatinny_file="pom.xml"
    picatinny_needle="<picatinny.version>${expected_picatinny_version}</picatinny.version>"
    wrapper_file="mvnw"
    compile_cmd="./mvnw -q gatling:test -Dgatling.simulationClass=${debug_simulation}"
    override_name="orders-api-kotlin-maven"
    override_name_word="ordersapikotlinmaven"
    ;;
  java-gradle)
    build_tool="gradle"
    source_root="src/gatling/java"
    logback_file="src/gatling/resources/logback.xml"
    debug_file="${source_root}/org/example/performance/ordersapi/Debug.java"
    override_debug_file="${source_root}/org/example/performance/ordersapijavagradle/Debug.java"
    stability_file="${source_root}/org/example/performance/ordersapi/Stability.java"
    max_performance_file="${source_root}/org/example/performance/ordersapi/MaxPerformance.java"
    build_file="build.gradle"
    picatinny_file="build.gradle"
    picatinny_needle="gatling-picatinny_2.13:${expected_picatinny_version}"
    wrapper_file="gradlew"
    compile_cmd="./gradlew --no-daemon gatlingRun --simulation=${debug_simulation}"
    override_name="orders-api-java-gradle"
    override_name_word="ordersapijavagradle"
    ;;
  kotlin-gradle)
    build_tool="gradle"
    source_root="src/gatling/kotlin"
    logback_file="src/gatling/resources/logback.xml"
    debug_file="${source_root}/org/example/performance/ordersapi/Debug.kt"
    override_debug_file="${source_root}/org/example/performance/ordersapikotlingradle/Debug.kt"
    stability_file="${source_root}/org/example/performance/ordersapi/Stability.kt"
    max_performance_file="${source_root}/org/example/performance/ordersapi/MaxPerformance.kt"
    build_file="build.gradle.kts"
    picatinny_file="build.gradle.kts"
    picatinny_needle="gatling-picatinny_2.13:${expected_picatinny_version}"
    wrapper_file="gradlew"
    compile_cmd="./gradlew --no-daemon gatlingRun --simulation=${debug_simulation}"
    override_name="orders-api-kotlin-gradle"
    override_name_word="ordersapikotlingradle"
    ;;
  *)
    echo "Unsupported template: ${template}" >&2
    exit 1
    ;;
esac

# Compile-only command per build tool. Used for the plugin render: smoke has no
# Kafka/JDBC/AMQP services, so we only prove the plugin code compiles. Running
# the (now asserted) Debug simulation against missing services is covered by the
# integration job, which has real brokers.
case "${build_tool}" in
  sbt) build_only_cmd="sbt -batch Gatling/compile" ;;
  gradle) build_only_cmd="./gradlew --no-daemon gatlingClasses" ;;
  maven) build_only_cmd="./mvnw -q test-compile" ;;
esac

source_ext="${debug_file##*.}"
kafka_actions_file="${source_root}/org/example/performance/ordersapi/cases/KafkaActions.${source_ext}"
kafka_scenario_file="${source_root}/org/example/performance/ordersapi/scenarios/KafkaScenario.${source_ext}"
plugin_source_dir="${workspace_root}/${template}/plugins/kafka"

mkdir -p "${registry_root}" "${default_dir}" "${override_dir}"
rm -f "${compile_log}"

cat >"${registry_root}/galaxio-registry.yaml" <<EOF
apiVersion: galaxio.io/v1
kind: TemplateRegistry
packs:
  - name: gatling
    source: local:${workspace_root}
EOF

export GALAXIO_CONFIG="${config_file}"

galaxio template configure --registry "local:${registry_root}" >/dev/null
galaxio template init "gatling/${template}" \
  --destination "${default_dir}" \
  --values "${values_file}"

galaxio template init "gatling/${template}" \
  --destination "${override_dir}" \
  --values "${values_file}" \
  --set "Name=${override_name}" \
  --set "NameWord=${override_name_word}"

if [[ "${template}" == "scala-sbt" ]]; then
  mkdir -p "${scenario_dir}" "${default_scenario_dir}"
  galaxio template init "gatling/${template}" \
    --destination "${scenario_dir}" \
    --values "${values_file}" \
    --set "ScenarioObject=OrdersScenario" \
    --set "DebugRequests=4" \
    --set "HttpExampleEnabled=false"
  require_scenario_inputs "${scenario_dir}/$(dirname "${debug_file}")"

  galaxio template init "gatling/${template}" \
    --destination "${default_scenario_dir}" \
    --values "${values_file}" \
    --set "ScenarioObject=HttpScenario" \
    --set "DebugRequests=1" \
    --set "HttpExampleEnabled=true"
  require_default_project "${default_dir}" "${default_scenario_dir}"
fi

grep -R "${override_name}" "${override_dir}" >/dev/null
test -f "${override_dir}/${override_debug_file}"

test -f "${default_dir}/${build_file}"
test -f "${default_dir}/${debug_file}"
grep -R "orders-api" "${default_dir}" >/dev/null
grep -R "org.example.performance" "${default_dir}/${source_root}" >/dev/null
grep -R "${picatinny_needle}" "${default_dir}/${picatinny_file}" >/dev/null
grep -R "Utility.banner(" "${default_dir}/${stability_file}" >/dev/null
grep -R "Utility.banner(" "${default_dir}/${max_performance_file}" >/dev/null

# Regression guard: since picatinny 1.23.0 the startup banner and diagnostics are emitted
# through SLF4J (logger org.galaxio.gatling.diagnostics) instead of stdout, and the library
# ships no logback.xml of its own. Without this binding in the generated logback.xml the root
# level swallows both and the simulations above print nothing — silently, with a green build.
# -F because the logger name is a literal, not a pattern (its dots are not wildcards).
test -f "${default_dir}/${logback_file}"
if ! grep -qF 'name="org.galaxio.gatling.diagnostics"' "${default_dir}/${logback_file}"; then
  echo "FAIL: ${template} logback.xml does not bind org.galaxio.gatling.diagnostics;" >&2
  echo "      picatinny >= 1.23.0 would emit the startup banner into the void." >&2
  exit 1
fi

if [[ -n "${wrapper_file}" ]]; then
  test -f "${default_dir}/${wrapper_file}"
  chmod +x "${default_dir}/${wrapper_file}"
fi

# Start WireMock so Gatling requests succeed
docker run -d --rm --name "smoke-wiremock-${template}" -p 8080:8080 wiremock/wiremock:3.10.0
trap 'docker stop "smoke-wiremock-${template}" 2>/dev/null || true' EXIT

until curl -sf http://localhost:8080/__admin/health >/dev/null 2>&1; do sleep 1; done

# Catch-all stub: any request → 200 {}
curl -sf -X POST http://localhost:8080/__admin/mappings \
  -H 'Content-Type: application/json' \
  -d '{"request":{"method":"ANY","urlPattern":".*"},"response":{"status":200,"headers":{"Content-Type":"application/json"},"body":"{}"}}'

set +e
(
  cd "${default_dir}"
  set -o pipefail
  eval "${compile_cmd}" 2>&1 | tee "${compile_log}"
)
compile_status=$?
set -e

if [[ "${compile_status}" -eq 0 ]]; then
  require_diagnostics "${compile_log}"
else
  report_build_failure base "${compile_log}"
fi

# Regression guard: logback must not dump its own config status to the console.
# (Protects the NopStatusListener fix; nested <if> in <root> would re-introduce it.)
if grep -qE 'IfNestedWithinSecondPhaseElement|\|-WARN in |\|-INFO in ' "${compile_log}"; then
  echo "FAIL: logback status noise present in ${template} run output" >&2
  grep -nE 'IfNestedWithinSecondPhaseElement|\|-WARN in |\|-INFO in ' "${compile_log}" >&2
  exit 1
fi

# -- plugin smoke (only when template ships plugin overlays) -----------
kafka_compile_status=0
if [[ -d "${plugin_source_dir}" ]]; then
  mkdir -p "${kafka_dir}"

  galaxio template init "gatling/${template}" \
    --destination "${kafka_dir}" \
    --values "${values_file}" \
    --set "KafkaPluginEnabled=true"

  # plugin files must appear when enabled
  test -f "${kafka_dir}/${kafka_actions_file}"
  test -f "${kafka_dir}/${kafka_scenario_file}"

  # plugin files must be absent in default render (no leakage)
  test ! -f "${default_dir}/${kafka_actions_file}"
  test ! -f "${default_dir}/${kafka_scenario_file}"

  # build file must reference kafka plugin dep
  grep -R "gatling-kafka-plugin" "${kafka_dir}/${picatinny_file}" >/dev/null

  if grep -q "kafka-streams" "${kafka_dir}/${picatinny_file}"; then
    echo "FAIL: ${template} adds kafka-streams to a Kafka build" >&2
    exit 1
  fi

  if [[ -n "${wrapper_file}" ]]; then
    chmod +x "${kafka_dir}/${wrapper_file}"
  fi

  set +e
  (
    cd "${kafka_dir}"
    set -o pipefail
    eval "${build_only_cmd}" 2>&1 | tee "${kafka_log}"
  )
  kafka_compile_status=$?
  set -e
  cat "${kafka_log}" >>"${compile_log}"
  if [[ "${kafka_compile_status}" -ne 0 ]]; then
    report_build_failure Kafka "${kafka_log}"
  fi
fi

duration="$(($(date +%s) - start_time))"
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  {
    echo "### ${template}"
    echo
    echo "- Build tool: \`${build_tool}\`"
    echo "- Compile command: \`${compile_cmd}\`"
    echo "- Default render: \`${default_dir}\`"
    echo "- Override render: \`${override_dir}\`"
    echo "- Compile log: \`${compile_log}\`"
    echo "- Duration: \`${duration}s\`"
    if [[ "${compile_status}" -eq 0 ]]; then
      echo "- Result: success"
    else
      echo "- Result: failure"
    fi
    if [[ -d "${plugin_source_dir}" ]]; then
      if [[ "${kafka_compile_status}" -eq 0 ]]; then
        echo "- Kafka plugin: success"
      else
        echo "- Kafka plugin: failure"
      fi
    fi
    echo
  } >>"${GITHUB_STEP_SUMMARY}"
fi

if [[ "${compile_status}" -ne 0 ]] || [[ "${kafka_compile_status}" -ne 0 ]]; then
  exit 1
fi
