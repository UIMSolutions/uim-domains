/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// An event broker service: where queues and topics live. Only running (or
/// degraded) brokers accept and hand out messages. The addresses are the
/// connection endpoints of the real broker (optional).
module uim.domains.events.entities.broker_service;

import uim.domains.events;

mixin(ShowModule!());

@safe:

struct BrokerService {
  mixin TenantEntity!BrokerServiceId;

  string name;
  string description;
  BrokerServiceStatus status = BrokerServiceStatus.provisioning;
  BrokerServiceType serviceType = BrokerServiceType.standard;
  BrokerServiceClass serviceClass = BrokerServiceClass.standardKilo;
  CloudProvider cloudProvider = CloudProvider.sap;
  string region;
  string datacenter;
  string version_;
  string msgVpnName;
  long maxConnections = 250;
  long maxQueueDepth; /// open messages per queue (0 = unlimited)
  long maxMessageSize = 1_048_576; /// bytes
  string smfUri;
  string mqttUri;
  string amqpUri;
  string restUri;
  string webSocketUri;
  string adminUrl;

  void validate() const {
    requireName(name);
    requireMaxLength(description, maxDescriptionLength, "description");
    requireMaxLength(region, 100, "region");
    requireMaxLength(datacenter, 100, "datacenter");
    requireMaxLength(version_, 50, "version");
    requireMaxLength(msgVpnName, 32, "msgVpnName");
    requireRange(maxConnections, 0, 1_000_000, "maxConnections");
    requireRange(maxQueueDepth, 0, 100_000_000, "maxQueueDepth");
    requireRange(maxMessageSize, 1, maxPayloadBytes, "maxMessageSize");
    requireAddress(smfUri, ["tcp", "tcps", "smf", "smfs"], "smfUri");
    requireAddress(mqttUri, ["mqtt", "mqtts", "tcp", "ssl", "ws", "wss"], "mqttUri");
    requireAddress(amqpUri, ["amqp", "amqps"], "amqpUri");
    requireAddress(restUri, ["http", "https"], "restUri");
    requireAddress(webSocketUri, ["ws", "wss"], "webSocketUri");
    requireAddress(adminUrl, ["http", "https"], "adminUrl");
  }
}

///
unittest {
  BrokerService b;
  b.name = "eu-prod";
  b.validate();
  b.adminUrl = "javascript:alert(1)";
  assert(failsWith(EventMeshErrorKind.invalid, () { b.validate(); }));
  b.adminUrl = "https://console.example.com";
  b.maxMessageSize = 0;
  assert(failsWith(EventMeshErrorKind.invalid, () { b.validate(); }));
}
