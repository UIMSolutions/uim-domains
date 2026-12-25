/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.entities.alert;

import uim.domains.logging.entities.base;
import uim.domains.logging.enumerations;
import uim.domains.logging.exceptions;
import uim.domains.logging.types;
import uim.domains.domain.types.ids;
import uim.domains.domain.types.ids.tenant;
import uim.domains.domain.types.ids.user;
import uim.domains.common.logentries.id;

@safe:

/// An alert raised by an alert rule. Lifecycle: open → acknowledged → resolved.
struct Alert {
  mixin TenantScoped!AlertId;

  AlertRuleId ruleId;
  string ruleName;
  AlertSeverity severity = AlertSeverity.warning;
  AlertState state = AlertState.open;
  string message;
  long matchCount;
  LogEntryId sampleLogEntryId;
  long triggeredAt;
  long lastMatchAt;
  UserId acknowledgedBy;
  long acknowledgedAt;
  UserId resolvedBy;
  long resolvedAt;

  void acknowledge(UserId user, long now) {
    if (state != AlertState.open)
      throw new ConflictException("Only open alerts can be acknowledged (state: " ~ cast(string) state ~ ")");
    state = AlertState.acknowledged;
    acknowledgedBy = user;
    acknowledgedAt = now;
    updatedAt = now;
  }

  void resolve(UserId user, long now) {
    if (state == AlertState.resolved)
      throw new ConflictException("Alert is already resolved");
    state = AlertState.resolved;
    resolvedBy = user;
    resolvedAt = now;
    updatedAt = now;
  }

  bool isActive() const {
    return state != AlertState.resolved;
  }
}

///
unittest {
  Alert a;
  a.acknowledge(UserId("u"), 10);
  assert(a.state == AlertState.acknowledged && a.acknowledgedAt == 10);
  bool failed;
  try a.acknowledge(UserId("u"), 11); catch (ConflictException) failed = true;
  assert(failed);
  a.resolve(UserId("u"), 12);
  assert(!a.isActive);
}
