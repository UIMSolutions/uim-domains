/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.enumerations.alerting;

@safe:

enum ThresholdOperator : string {
  greaterThan = "greaterThan",
  greaterOrEqual = "greaterOrEqual",
  lessThan = "lessThan",
  lessOrEqual = "lessOrEqual",
  equal = "equal",
  notEqual = "notEqual",
}

/// Order of the members = escalation order.
enum AlertSeverity : string {
  info = "info",
  warning = "warning",
  critical = "critical",
  fatal = "fatal",
}

enum AlertState : string {
  open = "open",
  acknowledged = "acknowledged",
  resolved = "resolved",
}

/// What raised an alert.
enum AlertSource : string {
  metric = "metric",
  healthCheck = "healthCheck",
}

/// Escalation rank (string enums must not be compared with < / >).
int rank(AlertSeverity s) pure nothrow @nogc {
  final switch (s) {
  case AlertSeverity.info: return 0;
  case AlertSeverity.warning: return 1;
  case AlertSeverity.critical: return 2;
  case AlertSeverity.fatal: return 3;
  }
}

///
unittest {
  assert(AlertSeverity.critical.rank > AlertSeverity.warning.rank);
  assert(AlertSeverity.info.rank < AlertSeverity.fatal.rank);
}
