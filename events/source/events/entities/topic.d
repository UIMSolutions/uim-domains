/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// A topic of a broker: the address ("orders/eu/created") publishers send
/// to. A topic may demand a schema for its messages.
module uim.domains.events.entities.topic;

import uim.domains.events;

mixin(ShowModule!());

@safe:

struct Topic {
  mixin TenantEntity!TopicId;

  BrokerServiceId brokerServiceId;
  EventSchemaId schemaId; /// payloads are checked against it ("" = any payload)
  string name;
  string description;
  TopicStatus status = TopicStatus.active;
  string topicString;
  long maxMessageSize = 1_048_576; /// bytes
  bool publishEnabled = true;
  bool subscribeEnabled = true;

  void validate() const {
    requireName(name);
    requireMaxLength(description, maxDescriptionLength, "description");
    requireTopicString(topicString);
    requireRange(maxMessageSize, 1, maxPayloadBytes, "maxMessageSize");
  }
}

///
unittest {
  Topic t;
  t.name = "Orders created";
  t.topicString = "orders/eu/created";
  t.validate();
  t.topicString = "orders/*/created";
  assert(failsWith(EventMeshErrorKind.invalid, () { t.validate(); }), "no wildcards in the address of a topic");
}
