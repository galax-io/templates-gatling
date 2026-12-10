# How to customize project identity and toolchain versions

## Set project name and package coordinates

When your service name contains hyphens or spaces, or when you use a custom package prefix, pass both halves of each coupled pair:

```bash
galaxio template init gatling/scala-sbt \
  --set Name=orders-api \
  --set NameWord=ordersApi \
  --set Package=org.example.perf \
  --set PackagePath=org/example/perf \
  -d ./perf-tests
```

- Set `NameWord` to a valid identifier with no hyphens, spaces, or dots.
- Set `PackagePath` to `Package` with `.` replaced by `/`, or source directories and `package` declarations will mismatch.

## Pin language, build tool, and framework versions

Override JDK, Scala, Kotlin, build tool, or Gatling versions for your template (all default version inputs are listed in [the compatibility tables](../../README.md#inputs)):

```bash
galaxio template init gatling/java-maven \
  --set JavaVersion=21 \
  --set MavenVersion=3.9.16 \
  --set GatlingVersion=3.13.5 \
  --set GatlingPicatinnyVersion=1.25.0 \
  -d ./perf-tests
```

When overriding `GatlingVersion` in Gradle templates (`scala-gradle`, `java-gradle`, `kotlin-gradle`), also set `GatlingGradlePluginVersion` to a matching `io.gatling.gradle` release.

## Reuse shared defaults with `--values`

Store team-wide mirror versions or load defaults in a YAML file and pass `--values`; inline `--set` flags override `--values` entries:

```bash
galaxio template init gatling/kotlin-gradle \
  --values ./team-defaults.yaml \
  --set Name=checkout-api \
  --set NameWord=checkoutApi \
  -d ./checkout-perf
```

## Override load and target parameters at run time

Override `simulation.conf` keys at run time via JVM `-D<key>=<value>` properties without re-rendering:

```bash
sbt -batch -DbaseUrl=https://staging.example.com -Dintensity="120 rpm" \
  "Gatling/testOnly org.example.perf.ordersApi.Stability"
```

Pass the same `-DbaseUrl=... -Dintensity=...` flags to `./mvnw -q gatling:test` or `./gradlew --no-daemon gatlingRun` (see [Build and simulation commands](../reference/templates.md#build-and-simulation-commands) and [`simulation.conf` inputs](../reference/inputs.md#runtime-simulation-and-logging-inputs-all-templates)).
