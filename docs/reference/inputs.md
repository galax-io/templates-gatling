# Simulation, Plugin Connection, and Logging Inputs Reference

Common project/version inputs, language/build-tool version pins, and plugin enable/version flags are auto-generated in the [README Inputs tables](../../README.md#inputs). This reference documents the `simulation.conf`, plugin connection, and Logback keys generated into rendered projects. All template inputs accept `type: string`.

## Runtime simulation and logging inputs (all templates)

Written to `<resourceRoot>/simulation.conf`; override at render time with `--set <Input>=...` or at runtime with `-D<simulation.conf key>=...`:

| Input | Default | `simulation.conf` key |
| --- | --- | --- |
| `BaseUrl` | `http://localhost` | `baseUrl` |
| `BaseAuthUrl` | `http://localhost/auth` | `baseAuthUrl` |
| `WsBaseUrl` | `ws://localhost/ws` | `wsBaseUrl` |
| `Intensity` | `60 rpm` | `intensity` |
| `StagesNumber` | `"2"` | `stagesNumber` |
| `RampDuration` | `1 second` | `rampDuration` |
| `StageDuration` | `1 second` | `stageDuration` |
| `TestDuration` | `5 seconds` | `testDuration` |
| `Pacing` | `1 second` | `pacing` |
| `ScenarioName` | `Synthetic business flow` | `scenarioName` |
| `StartupBannerEnabled` | `"true"` | `picatinny.startup.banner.enabled` |
| `DiagnosticsEnabled` | `"false"` | `picatinny.diagnostics.enabled` |

## Optional plugin connection inputs

Written to `simulation.conf` only when `<Plugin>PluginEnabled=true` (see [README Optional plugin modules](../../README.md#optional-plugin-modules) for plugin version inputs):

| Input | Default | Plugin | `simulation.conf` key |
| --- | --- | --- | --- |
| `KafkaUrl` | `localhost:9092` | Kafka | `kafkaUrl` |
| `KafkaTopic` | `myTopic` | Kafka | `kafkaTopic` |
| `DbUrl` | `jdbc:postgresql://localhost:5432/postgres` | JDBC | `dbUrl` |
| `DbUser` | `postgres` | JDBC | `dbUser` |
| `DbPassword` | `postgres` | JDBC | `dbPassword` |
| `AmqpHost` | `localhost` | AMQP | `amqpHost` |
| `AmqpPort` | `"5672"` | AMQP | `amqpPort` |
| `AmqpLogin` | `guest` | AMQP | `amqpLogin` |
| `AmqpPassword` | `guest` | AMQP | `amqpPassword` |
| `AmqpQueue` | `my_queue` | AMQP | `amqpQueue` |

## Runtime Logback properties

Generated projects read these JVM system properties (`-D...`) or environment variables in `logback.xml`:

| Property | Default / Trigger | Effect |
| --- | --- | --- |
| `CONSOLE_LOGGING` | `ON` enables `CONSOLE`; `OFF` suppresses `BANNER` | Controls console appender and Picatinny banner output. |
| `FILE_LOGGING` | `ON` enables `ASYNC_FILE` | Writes rolling logs (`100MB` max file, `5` history, `500MB` total) to `target/gatling-%d{yyyy-MM-dd}.%i.log`. |
| `GRAYLOG_LOGGING` | `ON` attaches `ASYNC_GELF` to root | Routes root logger to `ASYNC_GELF`. |
| `ROOT_LOGGING_LEVEL` | `ERROR` | Sets root Logback level. |
| `PROJECT` | `debug` | Prefix token used in `CONSOLE` and `FILE` encoder patterns. |
