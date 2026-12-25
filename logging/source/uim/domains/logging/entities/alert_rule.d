/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.entities.alert_rule;

import uim.domains.logging.entities.base;
import uim.domains.logging.enumerations;
import uim.domains.logging.types;
import uim.domains.domain.types.ids.tenant;
import uim.domains.domain.types.ids.user;

@safe:

/// Condition on incoming log entries that raises an alert.
struct AlertRule {
  mixin TenantScoped!AlertRuleId;

  string name;
  string description;
  AlertCondition condition = AlertCondition.contains;
  /// message | source | componentName | resourceType | level | attributes.<key>
  string field = "message";
  string pattern;
  /// Only entries of at least this level are evaluated.
  LogLevel minLevel = LogLevel.trace;
  /// Restrict the rule to one stream (empty = all).
  LogStreamId streamId;
  double thresholdValue = 0;
  ThresholdOperator thresholdOperator = ThresholdOperator.greaterThan;
  int evaluationWindowSeconds = 300;
  /// Do not raise a new alert while one for this rule is still open.
  bool suppressWhileOpen = true;
  AlertSeverity severity = AlertSeverity.warning;
  NotificationChannelId[] channelIds;
  bool isEnabled = true;
}
