/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.enumerations.alerting;

@safe:

/// How an alert rule matches log entries.
enum AlertCondition : string {
  /// field contains pattern (case-insensitive)
  contains = "contains",
  /// field matches the regular expression in pattern
  regex = "regex",
  /// number of matching entries within the window compared to thresholdValue
  threshold = "threshold",
}

enum ThresholdOperator : string {
  greaterThan = "gt",
  greaterOrEqual = "ge",
  lessThan = "lt",
  lessOrEqual = "le",
  equal = "eq",
}

enum AlertSeverity : string {
  info = "info",
  warning = "warning",
  error = "error",
  critical = "critical",
}

enum AlertState : string {
  open = "open",
  acknowledged = "acknowledged",
  resolved = "resolved",
}
