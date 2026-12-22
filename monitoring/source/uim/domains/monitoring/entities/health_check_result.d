/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.entities.health_check_result;

import uim.domains.monitoring.entities.base;
import uim.domains.monitoring.enumerations;
import uim.domains.monitoring.types;

@safe:

/// Outcome of one execution of a health check.
struct HealthCheckResult {
  mixin TenantScoped!HealthCheckResultId;

  HealthCheckId checkId = HealthCheckId.init;
  MonitoredResourceId resourceId = MonitoredResourceId.init;
  CheckStatus status = CheckStatus.unknown;
  double value = 0;
  string message;
  int responseTimeMs;
  int httpStatusCode;
  long executedAt;
  ResultOrigin origin = ResultOrigin.agent;
}
