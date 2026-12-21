/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// A message queue of a broker: messages published to a matching
/// subscription (or directly to the queue) wait here until a consumer
/// receives and acknowledges them. ingressEnabled / egressEnabled stop the
/// input or the output; the dead message queue takes what expires or cannot
/// be delivered.
module uim.domains.events.entities.event_queue;

import uim.domains.events;

mixin(ShowModule!());

@safe:

struct EventQueue {
  mixin TenantEntity!EventQueueId;

  BrokerServiceId brokerServiceId;
  string name;
  string description;
  QueueType queueType = QueueType.durable;
  QueueAccessType accessType = QueueAccessType.exclusive;
  QueueStatus status = QueueStatus.active;
  long maxMsgSpoolUsage = 100; /// MB (0 = no messages are spooled)
  long maxBindCount = 1000;
  long maxMsgSize = 1_048_576; /// bytes
  long maxRedeliveryCount = 5; /// 0 = redeliver for ever
  long maxTtl; /// seconds; 0 = messages do not expire by the queue
  EventQueueId deadMessageQueue;
  string owner; /// client user name
  QueuePermission permission = QueuePermission.noAccess;
  bool ingressEnabled = true;
  bool egressEnabled = true;

  long spoolBytes() const {
    return maxMsgSpoolUsage * 1024 * 1024;
  }

  bool accepts() const {
    return status == QueueStatus.active && ingressEnabled;
  }

  bool delivers() const {
    return (status == QueueStatus.active || status == QueueStatus.shuttingDown) && egressEnabled;
  }

  void validate() const {
    requireName(name);
    requireMaxLength(description, maxDescriptionLength, "description");
    requireRange(maxMsgSpoolUsage, 0, 6_000_000, "maxMsgSpoolUsage");
    requireRange(maxBindCount, 0, 10_000, "maxBindCount");
    requireRange(maxMsgSize, 1, maxPayloadBytes, "maxMsgSize");
    requireRange(maxRedeliveryCount, 0, 255, "maxRedeliveryCount");
    requireRange(maxTtl, 0, 10 * 365 * 86_400L, "maxTtl");
    requireMaxLength(owner, 200, "owner");
    if (!deadMessageQueue.isNull && deadMessageQueue == id)
      throw EventMeshException.ruleViolation("rule.ownDeadMessageQueue", name);
  }
}

///
unittest {
  EventQueue q;
  q.id = EventQueueId.fromValue("q");
  q.name = "orders";
  q.validate();
  assert(q.accepts && q.delivers && q.spoolBytes == 100 * 1024 * 1024);
  q.status = QueueStatus.shuttingDown;
  assert(!q.accepts && q.delivers, "drained while shutting down");
  q.deadMessageQueue = q.id;
  assert(failsWith(EventMeshErrorKind.ruleViolation, () { q.validate(); }));
}
