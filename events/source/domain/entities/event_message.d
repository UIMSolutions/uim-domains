/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// One delivery of a published message. Publishing to a topic creates one
/// copy per queue (or queueless subscription) that wants the message; the
/// copies share the publicationId. Copies without a target tell why the
/// message went nowhere (status rejected, statusReason).
module uim.domains.events.entities.event_message;

import uim.domains.events;

mixin(ShowModule!());

@safe:

/// Largest payload of a message (30 MB, as in PubSub+ guaranteed messaging).
enum long maxPayloadBytes = 30 * 1024 * 1024;

struct EventMessage {
  mixin EntityMixin!EventMessageId;

  string publicationId; /// common to all copies of one publication
  BrokerServiceId brokerServiceId = BrokerServiceId(NULLID);
  TopicId topicId = TopicId(NULLID);
  EventQueueId queueId = EventQueueId(NULLID);
  EventSubscriptionId subscriptionId = EventSubscriptionId(NULLID);
  EventApplicationId publisherId = EventApplicationId(NULLID);
  string correlationId;
  string contentType = "application/json";
  string payload;
  long payloadBytes;
  DeliveryMode deliveryMode = DeliveryMode.persistent;
  MessageStatus status = MessageStatus.pending;
  string statusReason; /// stored message (key and arguments, see decodeMessage)
  MessagePriority priority = MessagePriority.normal;
  string topicString;
  string replyTo;
  long timeToLive; /// seconds; 0 = does not expire
  long expiresAt; /// std time; 0 = never
  long sequenceNumber; /// per broker
  long redeliveryCount;
  long publishedAt; /// std time
  long deliveredAt;
  long acknowledgedAt;

  bool isOpen() const {
    return .isOpen(status);
  }

  bool isExpiredAt(long now) const {
    return isOpen && expiresAt > 0 && expiresAt <= now;
  }

  /// The content of a message to be published.
  void validate() const {
    requireText(payload, "payload");
    requireMaxLength(contentType, 200, "contentType");
    requireMaxLength(correlationId, 200, "correlationId");
    requireMaxLength(replyTo, 250, "replyTo");
    requireRange(timeToLive, 0, 10 * 365 * 86_400L, "timeToLive");
    if (payload.length > maxPayloadBytes)
      throw EventMeshException.invalid("error.tooLarge", "@field.payload", maxPayloadBytes.to!string);
  }

  /// Hand it to a consumer.
  void deliver(long now) {
    status = MessageStatus.delivered;
    deliveredAt = now;
  }

  void acknowledge(long now) {
    if (status != MessageStatus.delivered)
      throw EventMeshException.ruleViolation("rule.notDelivered", id.isAssigned ? id.value : "", "@enum." ~ cast(string) status);
    status = MessageStatus.acknowledged;
    acknowledgedAt = now;
  }

  /// Not processed (rejected by the consumer, not acknowledged in time):
  /// back to pending, or dead-lettered when the redeliveries are used up
  /// (limit 0: for ever). Returns true if it is dead now.
  bool returnToQueue(long redeliveryLimit, string reason) {
    if (status != MessageStatus.delivered)
      throw EventMeshException.ruleViolation("rule.notDelivered", id.isAssigned ? id.value : "", "@enum." ~ cast(string) status);
    if (redeliveryLimit > 0 && redeliveryCount >= redeliveryLimit) {
      status = MessageStatus.deadLettered;
      statusReason = encodeMessage("reason.redeliveries", redeliveryLimit.to!string);
      return true;
    }
    redeliveryCount++;
    status = MessageStatus.pending;
    statusReason = reason;
    return false;
  }

  void expire() {
    status = MessageStatus.expired;
    statusReason = encodeMessage("reason.expired");
  }
}

/// The smaller time to live of two (0 = none).
long shorterTtl(long a, long b) pure {
  return a == 0 ? b : b == 0 ? a : min(a, b);
}

///
unittest {
  EventMessage m;
  m.id = EventMessageId.fromValue("m");
  assert(failsWith(EventMeshErrorKind.invalid, () { m.validate(); }), "payload required");
  m.payload = "{}";
  m.validate();
  assert(failsWith(EventMeshErrorKind.ruleViolation, () { m.acknowledge(1); }), "not delivered yet");
  m.deliver(5);
  assert(!m.returnToQueue(1, "reason.rejected") && m.redeliveryCount == 1 && m.status == MessageStatus.pending);
  m.deliver(6);
  assert(m.returnToQueue(1, "reason.rejected") && m.status == MessageStatus.deadLettered && !m.isOpen);
  EventMessage n;
  n.expiresAt = 10;
  assert(!n.isExpiredAt(9) && n.isExpiredAt(10));
  n.expire();
  assert(!n.isExpiredAt(10) && shorterTtl(0, 5) == 5 && shorterTtl(3, 5) == 3 && shorterTtl(0, 0) == 0);
}
