/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// A subscription: which messages of a broker (topic filter with the
/// wildcards "*" and ">", optional selector) go to which queue (queueBased)
/// or are kept for the subscription itself (direct, topicEndpoint).
module uim.domains.events.entities.event_subscription;

import uim.domains.events;

mixin(ShowModule!());

@safe:

struct EventSubscription {
  mixin EntityMixin!EventSubscriptionId;

  BrokerServiceId brokerServiceId = BrokerServiceId(NULLID);
  TopicId topicId = TopicId(NULLID);
  EventQueueId queueId = EventQueueId(NULLID);
  EventApplicationId applicationId = EventApplicationId(NULLID);
  string name;
  string description;
  SubscriptionStatus status = SubscriptionStatus.active;
  SubscriptionType subscriptionType = SubscriptionType.queueBased;
  DeliveryMode deliveryMode = DeliveryMode.persistent;
  string topicFilter; /// "orders/>"; the topic string of the topic if empty
  string selector; /// "priority = 'high' AND contentType = 'application/json'"
  long maxRedeliveryCount = 5; /// without a queue; the queue's limit wins
  long maxTtl; /// seconds; 0 = no expiry by the subscription
  long messageCount; /// messages delivered to it so far
  long lastMessageAt; /// std time

  void validate() const {
    requireName(name);
    requireMaxLength(description, maxDescriptionLength, "description");
    requireTopicFilter(topicFilter);
    parseSelector(selector);
    requireRange(maxRedeliveryCount, 0, 255, "maxRedeliveryCount");
    requireRange(maxTtl, 0, 10 * 365 * 86_400L, "maxTtl");
    if (subscriptionType == SubscriptionType.queueBased && queueId.isNull)
      throw EventMeshException.invalid("error.required", "@field.queueId");
    if (subscriptionType != SubscriptionType.queueBased && !queueId.isNull)
      throw EventMeshException.invalid("error.queueOnlyQueueBased", cast(string) subscriptionType);
  }
}

///
unittest {
  EventSubscription s;
  s.name = "orders to billing";
  s.topicFilter = "orders/>";
  assert(failsWith(EventMeshErrorKind.invalid, () { s.validate(); }), "a queue is required");
  s.queueId = EventQueueId.fromValue("billing");
  s.validate();
  s.selector = "price > 5";
  assert(failsWith(EventMeshErrorKind.invalid, () { s.validate(); }), "unsupported selector");
}
