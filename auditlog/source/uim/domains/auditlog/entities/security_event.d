/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.auditlog.entities.security_event;

import uim.domains.auditlog;
import uim.foundation.core.datatypes.uuids.nulls : NULLID;

mixin(ShowModule!());

@safe:
/// Enriched security event — login/logout, auth failures, privilege changes.
struct SecurityEvent {
  mixin EntityMixin!(SecurityEventId);

  AuditLogId auditLogId; // references the parent audit entry
   UserId userId = UserId.init;
  string userName;
  string eventType; // e.g., "login", "loginFailed", "mfaChallenge"
  string ipAddress;
  string userAgent;
  string clientId; // OAuth client id
  string identityProvider;
  string authMethod; // e.g., "password", "mfa", "sso", "certificate"
  AuditOutcome outcome = AuditOutcome.success;
  string failureReason;
  string riskLevel; // low, medium, high
  long timestamp;

  Json toJson() const {
    return entityToJson()
      .set("auditLogId", idToText(auditLogId))
      .set("userId", idToText(userId))
      .set("userName", userName)
      .set("eventType", eventType)
      .set("ipAddress", ipAddress)
      .set("userAgent", userAgent)
      .set("clientId", clientId)
      .set("identityProvider", identityProvider)
      .set("authMethod", authMethod)
      .set("outcome", outcome.to!string)
      .set("failureReason", failureReason)
      .set("riskLevel", riskLevel)
      .set("timestamp", timestamp);
  }
}
