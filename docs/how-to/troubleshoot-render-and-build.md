# How to troubleshoot render and compilation errors

Use the steps below when a rendered Gatling project fails to compile, resolve dependencies, or produce expected diagnostics output.

## Compilation fails with `package does not exist` or `not found: object`

`Package` and `PackagePath` were overridden inconsistently, so the directory path does not match the `package` declaration inside the source files.

Re-render with matching values into an empty directory (rendering over the old project overwrites your edits and leaves the old source files in place):

```bash
galaxio template init gatling/scala-sbt \
  --set Package=org.example.perf \
  --set PackagePath=org/example/perf \
  -d ./perf-tests
```

## Compilation fails with `not found: value <NameWord>` or invalid identifier error

`NameWord` contains characters that are invalid in a Java, Scala, or Kotlin identifier (such as hyphens, spaces, or dots).

Keep hyphens or spaces in `Name` if needed, and re-render into an empty directory with an alphanumeric identifier in `NameWord`:

```bash
galaxio template init gatling/scala-sbt \
  --set Name=orders-api \
  --set NameWord=ordersApi \
  -d ./perf-tests
```

## Plugin dependency resolution fails

If a plugin version cannot be resolved from Maven Central or your corporate mirror:

- Override the version at render time (for example `--set KafkaPluginVersion=2.2.0`) using a version published on Maven Central.
- If you pinned `KafkaPluginVersion` below `1.3.0`, verify your mirror proxies `https://packages.confluent.io/maven/`.

## Build fails behind a corporate artifact mirror

Generated `build.sbt`, `pom.xml`, `build.gradle`, and `build.gradle.kts` files resolve dependencies from Maven Central (plus `packages.confluent.io` when `KafkaPluginEnabled=true`).

After rendering, configure your build tool (`~/.sbt/repositories`, `~/.m2/settings.xml`, or Gradle init scripts / `repositories {}`) to route through your corporate repository mirror.

## Template renders but `sbt`, `./mvnw`, or `./gradlew` fails to run

- **`sbt: command not found`:** Install sbt before running `scala-sbt` simulations; `galaxio template init` only renders files and does not install build tools.
- **`./mvnw: Permission denied` or `./gradlew: Permission denied`:** Make the wrapper script executable (`chmod +x ./mvnw` or `chmod +x ./gradlew`).
- **`java.lang.UnsupportedClassVersionError`:** Check `java -version` and ensure your active JDK matches or exceeds the `JavaVersion` used at render time (default `17`).

## Startup banner or diagnostics do not appear in console output

If `Debug` runs with `DiagnosticsEnabled=true` or `Stability`/`MaxPerformance` runs with `StartupBannerEnabled=true` and prints no banner or diagnostics:

- Confirm `CONSOLE_LOGGING` is not set to `OFF` in your environment or JVM properties.
- Confirm `src/<test|gatling>/resources/logback.xml` still binds `org.galaxio.gatling.diagnostics` at level `INFO` and `janino` (`3.1.12`) remains on the build classpath.

For input constraints and Logback property definitions, see the [Template Inputs Reference](../reference/inputs.md).
