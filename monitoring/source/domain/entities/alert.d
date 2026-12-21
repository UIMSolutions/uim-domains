/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.entities.alert;

import uim.domains.monitoring.entities.base;
import uim.domains.monitoring.enumerations;
import uim.domains.monitoring.exceptions;
import uim.domains.monitoring.types;

@safe:

/// Raised by a breached alert rule or a failing health check.
struct Alert {
  mixin TenantScoped!AlertId;

  AlertSource source = AlertSource.metric;
  AlertRuleId ruleId;
  HealthCheckId checkId;
  MonitoredResourceId resourceId;
  /// rule or check name at the time the alert was raised
  string ruleName;
  string metricName;
  double currentValue = 0;
  double thresholdValue = 0;
  ThresholdOperator operator_ = ThresholdOperator.greaterThan;
  AlertSeverity severity = AlertSeverity.warning;
  AlertState state = AlertState.open;
  string message;
  /// Number of evaluations that confirmed the problem while the alert was active.
  int occurrences = 1;
  long triggeredAt;
  long lastSeenAt;
  UserId acknowledgedBy;
  long acknowledgedAt;
  /// "system" when resolved automatically
  UserId resolvedBy;
  long resolvedAt;

  bool isActive() const pure nothrow @nogc {
    return state != AlertState.resolved;
  }

  void acknowledge(UserId user, long now) {
    if (state != AlertState.open)
      throw new ConflictException("Only open alerts can be acknowledged (state is '" ~ cast(string) state ~ "')");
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
}

///
unittest {
  Alert a;
  a.acknowledge(UserId("u"), 10);
  assert(a.state == AlertState.acknowledged && a.isActive);
  bool conflict;
  try a.acknowledge(UserId("u"), 11); catch (ConflictException) conflict = true;
  assert(conflict);
  a.resolve(UserId("system"), 12);
  assert(!a.isActive && a.resolvedAt == 12);
}
