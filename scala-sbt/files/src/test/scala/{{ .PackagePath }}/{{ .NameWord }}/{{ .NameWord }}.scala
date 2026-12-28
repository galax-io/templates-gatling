package {{ .Package }}

import io.gatling.core.Predef._
import io.gatling.http.Predef._
{{- if eq .KafkaPluginEnabled "true" }}
import org.apache.kafka.clients.producer.ProducerConfig
import org.galaxio.gatling.kafka.Predef.kafka
{{- end }}
{{- if eq .JdbcPluginEnabled "true" }}
import org.galaxio.gatling.jdbc.Predef._
import scala.concurrent.duration.DurationInt
{{- end }}
{{- if eq .AmqpPluginEnabled "true" }}
import org.galaxio.gatling.amqp.Predef._
{{- end }}
import org.galaxio.gatling.config.SimulationConfig._
package object {{ .NameWord }} {

  val httpProtocol = http
    .baseUrl(baseUrl)
    .acceptHeader("application/json")
    .contentTypeHeader("application/json")
    .disableFollowRedirect
{{- if eq .KafkaPluginEnabled "true" }}

  @scala.annotation.nowarn("cat=deprecation")
  val kafkaProtocol = kafka
    .properties(
      Map(
        ProducerConfig.ACKS_CONFIG                   -> "1",
        ProducerConfig.BOOTSTRAP_SERVERS_CONFIG      -> getStringParam("kafkaUrl"),
        ProducerConfig.KEY_SERIALIZER_CLASS_CONFIG   -> "org.apache.kafka.common.serialization.StringSerializer",
        ProducerConfig.VALUE_SERIALIZER_CLASS_CONFIG -> "org.apache.kafka.common.serialization.StringSerializer",
      ),
    )
{{- end }}
{{- if eq .JdbcPluginEnabled "true" }}

  @scala.annotation.nowarn("cat=deprecation")
  val jdbcProtocol: io.gatling.core.protocol.Protocol = DB
    .url(getStringParam("dbUrl"))
    .username(getStringParam("dbUser"))
    .password(getStringParam("dbPassword"))
    .connectionTimeout(10.seconds)
    .protocolBuilder
{{- end }}
{{- if eq .AmqpPluginEnabled "true" }}

  @scala.annotation.nowarn("cat=deprecation")
  val amqpProtocol = amqp
    .connectionFactory(
      rabbitmq
        .host(getStringParam("amqpHost"))
        .port(getIntParam("amqpPort"))
        .username(getStringParam("amqpLogin"))
        .password(getStringParam("amqpPassword"))
        .vhost("/"),
    )
    .replyTimeout(10000)
    .consumerThreadsCount(1)
    .usePersistentDeliveryMode
{{- end }}

}
