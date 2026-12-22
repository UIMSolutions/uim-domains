/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.entities.alert_rule;

import uim.domains.monitoring.entities.base;
import uim.domains.monitoring.enumerations;
import uim.domains.monitoring.types;

@safe:

/// Threshold rule on a metric. The data points of the evaluation window are
/// aggregated and compared against the critical, then the warning threshold.
struct AlertRule {
  mixin TenantScoped!AlertRuleId;

  string name;
  string description;
  string metricName;
  /// Restrict the rule to one resource (empty = every resource reporting the metric).
  MonitoredResourceId resourceId;
  ThresholdOperator operator_ = ThresholdOperator.greaterThan;
  AggregationMethod aggregation = AggregationMethod.average;
  bool warningEnabled = true;
  double warningThreshold = 0;
  bool criticalEnabled = true;
  double criticalThreshold = 0;
  int evaluationPeriodSeconds = 300;
  /// Number of consecutive breaching evaluations before an alert is raised.
  int consecutiveBreaches = 1;
  /// Resolve the alert automatically once the value is back to normal.
  bool autoResolve = true;
  NotificationChannelId[] channelIds;
  bool isEnabled = true;

  bool appliesTo(MonitoredResourceId resource) const pure nothrow @nogc {
    return !resourceId.isAssigned || resourceId == resource;
  }
}
