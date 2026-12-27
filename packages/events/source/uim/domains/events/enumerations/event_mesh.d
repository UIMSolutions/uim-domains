/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Business enumerations. String valued: the value is the API and storage
/// representation (parse with parseDomainEnum, case and "-"/"_" insensitive).
module uim.domains.events.enumerations.event_mesh;

import uim.domains.events;

mixin(ShowModule!());

@safe:

// ── broker services ─────────────────────────────────────────────────────────

enum BrokerServiceStatus : string {
  provisioning = "provisioning",
  running = "running",
  stopped = "stopped",
  updating = "updating",
  degraded = "degraded",
  failed = "failed",
  decommissioned = "decommissioned"
}

/// A broker that accepts and hands out messages (degraded: still working).
bool isOperational(BrokerServiceStatus s) pure {
  return s == BrokerServiceStatus.running || s == BrokerServiceStatus.degraded;
}

enum BrokerServiceType : string {
  enterprise = "enterprise",
  developer = "developer",
  standard = "standard",
  premium = "premium"
}

enum BrokerServiceClass : string {
  enterpriseKilo = "enterpriseKilo",
  enterpriseMega = "enterpriseMega",
  enterpriseGiga = "enterpriseGiga",
  developerKilo = "developerKilo",
  standardKilo = "standardKilo",
  standardMega = "standardMega"
}

enum CloudProvider : string {
  aws = "aws",
  azure = "azure",
  gcp = "gcp",
  sap = "sap",
  onPremise = "onPremise"
}

// ── queues, topics, subscriptions ───────────────────────────────────────────

enum QueueType : string {
  durable = "durable",
  nonDurable = "nonDurable",
  temporary = "temporary"
}

enum QueueAccessType : string {
  exclusive = "exclusive",
  nonExclusive = "nonExclusive"
}

enum QueueStatus : string {
  active = "active",
  inactive = "inactive",
  shuttingDown = "shuttingDown",
  pendingDelete = "pendingDelete"
}

/// What clients other than the owner may do with a queue.
enum QueuePermission : string {
  noAccess = "noAccess",
  readOnly = "readOnly",
  consume = "consume",
  modifyTopic = "modifyTopic",
  delete_ = "delete"
}

enum TopicStatus : string {
  active = "active",
  inactive = "inactive",
  pendingDelete = "pendingDelete"
}

enum SubscriptionStatus : string {
  active = "active",
  suspended = "suspended",
  pendingDelete = "pendingDelete"
}

/// queueBased: matching messages go to a queue; direct and topicEndpoint:
/// they are kept for the subscription itself.
enum SubscriptionType : string {
  direct = "direct",
  queueBased = "queueBased",
  topicEndpoint = "topicEndpoint"
}

// ── messages ────────────────────────────────────────────────────────────────

enum DeliveryMode : string {
  direct = "direct",
  persistent = "persistent",
  nonPersistent = "nonPersistent"
}

/// Lifecycle: pending → delivered → acknowledged; delivered → pending
/// (rejected by the consumer or not acknowledged in time) until the
/// redeliveries are used up → deadLettered; pending → expired. A message
/// that no subscription wants, or that a queue refuses, is rejected.
enum MessageStatus : string {
  pending = "pending",
  delivered = "delivered",
  acknowledged = "acknowledged",
  rejected = "rejected",
  expired = "expired",
  deadLettered = "deadLettered"
}

/// Open messages occupy the spool of their queue.
bool isOpen(MessageStatus s) pure {
  return s == MessageStatus.pending || s == MessageStatus.delivered;
}

enum MessagePriority : string {
  low = "low",
  normal = "normal",
  high = "high",
  urgent = "urgent"
}

/// 0 = first to be delivered
int deliveryRank(MessagePriority p) pure {
  final switch (p) {
  case MessagePriority.urgent:
    return 0;
  case MessagePriority.high:
    return 1;
  case MessagePriority.normal:
    return 2;
  case MessagePriority.low:
    return 3;
  }
}

// ── schemas, applications, bridges ──────────────────────────────────────────

enum SchemaFormat : string {
  json = "json",
  avro = "avro",
  protobuf = "protobuf",
  xml = "xml",
  asyncapi = "asyncapi"
}

/// draft → active → deprecated → retired (never back)
enum SchemaStatus : string {
  draft = "draft",
  active = "active",
  deprecated_ = "deprecated",
  retired = "retired"
}

enum EventApplicationStatus : string {
  registered = "registered",
  active = "active",
  suspended = "suspended",
  deregistered = "deregistered"
}

enum EventApplicationType : string {
  publisher = "publisher",
  subscriber = "subscriber",
  both = "both"
}

enum ProtocolType : string {
  smf = "smf",
  mqtt = "mqtt",
  amqp = "amqp",
  rest = "rest",
  jms = "jms",
  websocket = "websocket"
}

enum BridgeStatus : string {
  provisioning = "provisioning",
  active = "active",
  inactive = "inactive",
  degraded = "degraded",
  failed = "failed"
}

enum BridgeType : string {
  mesh = "mesh",
  vpn = "vpn",
  rest = "rest",
  kafka = "kafka",
  jms = "jms"
}

// ── tenants, notifications, audit log ───────────────────────────────────────

/// Subscription plan of a tenant (default quotas).
enum TenantPlan : string {
  free = "free",
  standard = "standard",
  enterprise = "enterprise"
}

/// A suspended tenant cannot log in or call the service.
enum TenantStatus : string {
  active = "active",
  suspended = "suspended"
}

/// Urgency of a notification of the header.
enum NotificationPriority : string {
  low = "low",
  medium = "medium",
  high = "high"
}

enum LogSeverity : string {
  info = "info",
  warning = "warning",
  error = "error"
}

/// Area of an audit log entry (derived from the event type).
enum LogCategory : string {
  security = "security", /// login, password, tokens
  administration = "administration", /// users, roles, tenants, log purge
  configuration = "configuration", /// brokers, queues, topics, subscriptions, schemas, applications, bridges
  messaging = "messaging", /// published, rejected, dead-lettered, purged messages
  system = "system" /// start, demo content, housekeeping
}

///
unittest {
  assert(isOperational(BrokerServiceStatus.degraded) && !isOperational(BrokerServiceStatus.stopped));
  assert(isOpen(MessageStatus.delivered) && !isOpen(MessageStatus.expired));
  assert(deliveryRank(MessagePriority.urgent) < deliveryRank(MessagePriority.low));
  assert(cast(string) SchemaStatus.deprecated_ == "deprecated");
}
