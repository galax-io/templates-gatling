# How to troubleshoot render and compilation errors

## Compilation fails with `package does not exist` or `not found: object`

`Package` and `PackagePath` were overridden inconsistently, so directory paths do not match source `package` declarations. Re-render into the directory using `--if-exists overwrite` with matching values (`PackagePath` = `Package` with `.` replaced by `/`), see [Set project name and package coordinates](customize-inputs.md#set-project-name-and-package-coordinates).

## Compilation fails with `not found: value <NameWord>` or invalid identifier error

`NameWord` contains characters invalid in a Java, Scala, or Kotlin identifier (hyphens, spaces, or dots). Keep hyphens or spaces in `Name`, and re-render using `--if-exists overwrite` with an alphanumeric identifier in `NameWord`.

## Plugin dependency resolution fails

If a plugin version fails to resolve from Maven Central or your corporate mirror:

- Override the version at render time (for example `--set KafkaPluginVersion=1.3.0`) to use a release published on Maven Central.
- If you pinned `KafkaPluginVersion` below `1.3.0`, verify your mirror proxies `https://packages.confluent.io/maven/`.

## Build fails behind a corporate artifact mirror

Generated `build.sbt`, `pom.xml`, `build.gradle`, and `build.gradle.kts` files resolve dependencies from Maven Central (plus `packages.confluent.io` when `KafkaPluginEnabled=true`). Configure `~/.sbt/repositories`, `~/.m2/settings.xml`, or Gradle `repositories {}` / init scripts to route through your mirror.

## Template renders but `sbt`, `./mvnw`, or `./gradlew` fails to run

- **`sbt: command not found`:** Install `sbt`; `galaxio template init` renders project files without installing build tools.
- **`./mvnw: Permission denied` or `./gradlew: Permission denied`:** Run `chmod +x ./mvnw` or `chmod +x ./gradlew`.
- **`java.lang.UnsupportedClassVersionError`:** Ensure your active JDK matches or exceeds the `JavaVersion` passed at render time (default `17`).

## Startup banner or diagnostics do not appear in console output

When `Debug` (`DiagnosticsEnabled=true`) or `Stability`/`MaxPerformance` (`StartupBannerEnabled=true`) prints no banner or diagnostics:

- Confirm `CONSOLE_LOGGING` is not set to `OFF` in environment variables or JVM properties (see [Runtime Logback properties](../reference/inputs.md#runtime-logback-properties)).
- Confirm `src/<test|gatling>/resources/logback.xml` still binds `org.galaxio.gatling.diagnostics` at level `INFO` and the `janino` dependency required for Logback `<if>` conditions remains on the classpath.
