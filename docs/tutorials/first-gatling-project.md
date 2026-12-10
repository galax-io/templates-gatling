# Scaffold and run your first Gatling project

Install `galaxio`, scaffold a Gatling Scala project from `scala-sbt`, and run the single-user `Debug` simulation against a local HTTP endpoint.

## Prerequisites

- Java 17 or newer (`java -version`)
- `sbt` 1.x (`sbt --version`)
- A local HTTP service returning `200` on `GET /` at `http://localhost:8080`

## Step 1: Install `galaxio` and scaffold the project

Install `galaxio` and verify it is on `PATH`:

```bash
curl -fsSL https://raw.githubusercontent.com/galax-io/galaxio-cli/main/scripts/install.sh | sh
galaxio --version
```

Scaffold `./perf-tests` from `gatling/scala-sbt`, passing both `Name` and `NameWord` so the generated package name is a valid Scala identifier (see [How to customize project identity and toolchain versions](../how-to/customize-inputs.md)):

```bash
galaxio template init gatling/scala-sbt \
  --set Name=orders-api \
  --set NameWord=ordersapi \
  --set Package=org.example.performance \
  --set PackagePath=org/example/performance \
  --set BaseUrl=http://localhost:8080 \
  -d ./perf-tests
```

This creates `build.sbt`, `project/`, `src/test/resources/simulation.conf` (with `baseUrl = "http://localhost:8080"`), and `src/test/scala/org/example/performance/ordersapi/`.

## Step 2: Compile the project

Enter `./perf-tests` and compile the test sources:

```bash
cd ./perf-tests
sbt -batch Gatling/compile
```

If compilation fails, see [How to troubleshoot render and compilation errors](../how-to/troubleshoot-render-and-build.md).

## Step 3: Verify the endpoint and run `Debug`

Confirm your local HTTP server returns `200` on `/` (`HttpActions.getMainPage` asserts status `200`):

```bash
curl -i http://localhost:8080/
```

Run the single-user `Debug` simulation (`atOnceUsers(1)`):

```bash
sbt -batch "Gatling/testOnly org.example.performance.ordersapi.Debug"
```

When the run finishes, Gatling prints request statistics and writes the HTML report to `target/gatling/debug-<timestamp>/index.html`.

Next: [Customize inputs and runtime flags](../how-to/customize-inputs.md) or [enable Kafka, JDBC, or AMQP plugins](../how-to/enable-plugins.md).
