/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// A bridge from one broker to another: messages published on the source
/// whose topic matches the subscriptions of the bridge are published on the
/// target too. Only active (or degraded) bridges forward.
module uim.domains.events.entities.mesh_bridge;

import uim.domains.events;

mixin(ShowModule!());

@safe:

struct MeshBridge {
  mixin TenantEntity!MeshBridgeId;

  BrokerServiceId sourceServiceId;
  BrokerServiceId targetServiceId;
  string name;
  string description;
  BridgeStatus status = BridgeStatus.provisioning;
  BridgeType bridgeType = BridgeType.mesh;
  string remoteAddress;
  string remoteVpnName;
  string[] topicSubscriptions; /// topic filters; empty: nothing is forwarded
  string[] queueBindings;
  bool tlsEnabled = true;
  bool compressedDataEnabled;
  long maxTtl; /// hops of a message
  long retryCount;
  long retryDelay = 3; /// seconds

  bool forwards(string topic) const {
    return (status == BridgeStatus.active || status == BridgeStatus.degraded)
      && topicSubscriptions.any!(p => topicMatches(p, topic));
  }

  void validate() const {
    requireName(name);
    requireMaxLength(description, maxDescriptionLength, "description");
    requireMaxLength(remoteAddress, 500, "remoteAddress");
    requireMaxLength(remoteVpnName, 32, "remoteVpnName");
    foreach (p; topicSubscriptions)
      requireTopicFilter(p, "topicSubscriptions");
    foreach (q; queueBindings)
      requireMaxLength(q, maxNameLength, "queueBindings");
    requireRange(maxTtl, 0, 255, "maxTtl");
    requireRange(retryCount, 0, 255, "retryCount");
    requireRange(retryDelay, 0, 255, "retryDelay");
    if (!sourceServiceId.isNull && sourceServiceId == targetServiceId)
      throw EventMeshException.ruleViolation("rule.bridgeSameBroker", name);
  }
}

///
unittest {
  MeshBridge b;
  b.name = "eu-us";
  b.sourceServiceId = BrokerServiceId.fromValue("eu");
  b.targetServiceId = BrokerServiceId.fromValue("us");
  b.topicSubscriptions = ["orders/>"];
  b.validate();
  assert(!b.forwards("orders/x"), "still provisioning");
  b.status = BridgeStatus.active;
  assert(b.forwards("orders/x") && !b.forwards("invoices/x"));
  b.targetServiceId = b.sourceServiceId;
  assert(failsWith(EventMeshErrorKind.ruleViolation, () { b.validate(); }));
}
