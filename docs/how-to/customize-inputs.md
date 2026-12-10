# How to customize project identity and toolchain versions

If you are scaffolding a Gatling project for an existing service, set your project coordinates, language version, and build-tool version at render time instead of editing generated files afterward.

## Set project name and package coordinates

When your service name contains hyphens or spaces, or when you use your organization's Java/Scala/Kotlin package prefix, pass both halves of each coupled pair:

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

If your CI runners or target environment require specific JDK, Scala, Kotlin, Maven, Gradle, or Gatling versions, override the relevant inputs for your template:

```bash
galaxio template init gatling/java-maven \
  --set JavaVersion=21 \
  --set MavenVersion=3.9.16 \
  --set GatlingVersion=3.13.5 \
  --set GatlingPicatinnyVersion=1.25.0 \
  --set Name=orders-api \
  --set NameWord=ordersApi \
  --set Package=org.example.perf \
  --set PackagePath=org/example/perf \
  -d ./perf-tests
```

If you are using a Gradle template (`scala-gradle`, `java-gradle`, or `kotlin-gradle`) and override `GatlingVersion`, set `GatlingGradlePluginVersion` to a compatible `io.gatling.gradle` release for that Gatling version.

## Reuse shared team defaults with a values file

If your team scaffolds multiple load-testing repositories with the same mirror-approved versions or load defaults, store them in a YAML file and pass `--values`:

```bash
galaxio template init gatling/kotlin-gradle \
  --values ./team-defaults.yaml \
  --set Name=checkout-api \
  --set NameWord=checkoutApi \
  -d ./checkout-perf
```

Inline `--set` flags override entries in the `--values` file.

## Override load and target parameters at run time

If you need to point a rendered project at a staging environment or adjust load without re-rendering, pass `-D<key>=<value>` JVM system properties when running a simulation:

- **sbt (`scala-sbt`):**

  ```bash
  sbt -batch -DbaseUrl=https://staging.example.com -Dintensity="120 rpm" \
    "Gatling/testOnly org.example.perf.ordersApi.Stability"
  ```

- **Maven (`java-maven`, `kotlin-maven`):**

  ```bash
  ./mvnw -q gatling:test \
    -Dgatling.simulationClass=org.example.perf.ordersApi.Stability \
    -DbaseUrl=https://staging.example.com \
    -Dintensity="120 rpm"
  ```

- **Gradle (`scala-gradle`, `java-gradle`, `kotlin-gradle`):**

  ```bash
  ./gradlew --no-daemon gatlingRun \
    --simulation=org.example.perf.ordersApi.Stability \
    -DbaseUrl=https://staging.example.com \
    -Dintensity="120 rpm"
  ```

For the full list of available inputs, defaults, and `simulation.conf` keys, see the [Template Inputs and Syntax Reference](../reference/inputs.md). For why `Package`/`PackagePath` and `Name`/`NameWord` are separate inputs, see [Design Decisions and Invariants](../explanation/design-decisions.md).
