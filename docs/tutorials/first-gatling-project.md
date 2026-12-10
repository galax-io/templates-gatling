# Scaffold and run your first Gatling project

In this tutorial we will install `galaxio`, scaffold a new Gatling Scala project from the `scala-sbt` template, and run the single-user `Debug` simulation against a local HTTP endpoint.

## Prerequisites

We need:

- `curl` and `sh` to install `galaxio`
- Java 17 or newer (`java -version`)
- `sbt` 1.x (`sbt --version`)
- A local HTTP service responding with `200` on `GET /` at `http://localhost:8080`

## Step 1: Install `galaxio` and create the project

First, we install `galaxio` and verify it is available on our `PATH`:

```bash
curl -fsSL https://raw.githubusercontent.com/galax-io/galaxio-cli/main/scripts/install.sh | sh
galaxio --version
```

Next, we create a new project directory named `perf-tests` from `gatling/scala-sbt`, passing both `Name` and `NameWord` so the generated package name is a valid Scala identifier (see [About design decisions and pack invariants](../explanation/design-decisions.md)):

```bash
galaxio template init gatling/scala-sbt \
  --set Name=orders-api \
  --set NameWord=ordersapi \
  --set Package=org.example.performance \
  --set PackagePath=org/example/performance \
  --set BaseUrl=http://localhost:8080 \
  -d ./perf-tests
```

Notice that `galaxio` creates `./perf-tests` containing `build.sbt`, `project/`, `src/test/resources/`, and `src/test/scala/org/example/performance/ordersapi/`.

## Step 2: Inspect the generated configuration and simulation

We move into the new project directory and list the generated files:

```bash
cd ./perf-tests
ls -la
```

We open `src/test/resources/simulation.conf` to verify our `baseUrl` value was written:

```bash
cat src/test/resources/simulation.conf
```

Notice that `baseUrl = "http://localhost:8080"` appears alongside the default load parameters (`intensity`, `stagesNumber`, `rampDuration`, `stageDuration`, `testDuration`, `pacing`, and `scenarioName`). We leave the remaining defaults untouched for our first run.

## Step 3: Compile the Gatling project

We run `sbt` in batch mode to compile the test sources and resolve Gatling and `gatling-picatinny` from Maven Central:

```bash
sbt -batch Gatling/compile
```

Notice that `sbt` downloads dependencies on the first run and exits with status `0` once compilation finishes. If compilation fails, see [How to troubleshoot render and compilation errors](../how-to/troubleshoot-render-and-build.md).

## Step 4: Start a local HTTP endpoint and run `Debug`

Before starting the simulation, we ensure a local HTTP server is listening on `http://localhost:8080/` and returning status `200` (the generated `HttpActions.getMainPage` checks for `status is 200`). For example, in a second terminal we can check reachability:

```bash
curl -i http://localhost:8080/
```

Back in `./perf-tests`, we run the `Debug` simulation:

```bash
sbt -batch "Gatling/testOnly org.example.performance.ordersapi.Debug"
```

Notice that `Debug` injects a single virtual user (`atOnceUsers(1)`), prints Gatling's request statistics table to the terminal, and asserts zero failed requests and at least one successful request. At the end of the run, Gatling prints the path to the generated HTML report under:

```text
target/gatling/debug-<timestamp>/index.html
```

## Next steps

We now have a working, compiled Gatling project and a baseline HTML report. From here:

- To customize Java, Kotlin, Maven, or Gradle projects, see [Templates and Pack Reference](../reference/templates.md) and [How to customize project identity and toolchain versions](../how-to/customize-inputs.md).
- To add Kafka, JDBC, or AMQP protocols alongside HTTP, see [How to test Kafka, PostgreSQL (JDBC), or RabbitMQ (AMQP) alongside HTTP](../how-to/enable-plugins.md).
