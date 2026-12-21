/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.entities.health_check;

import uim.domains.monitoring.entities.base;
import uim.domains.monitoring.enumerations;
import uim.domains.monitoring.types;

@safe:

/// Configuration of a health / availability check of one resource.
struct HealthCheck {
  mixin TenantScoped!HealthCheckId;

  MonitoredResourceId resourceId;
  string name;
  string description;
  CheckType checkType = CheckType.availability;
  bool isEnabled = true;
  int intervalSeconds = 60;

  /// availability / customHttp / certificate: endpoint to probe
  string url;
  /// "GET" or "HEAD"
  string httpMethod = "GET";
  /// Accepted HTTP status codes: "" (2xx/3xx), "200", "2xx", "200,204"
  string expectedStatus;
  /// customHttp: the response body must contain this text
  string expectedResponseContains;
  /// jmx (push-only): MBean object name and attribute
  string mbeanName;
  string mbeanAttribute;

  /// Thresholds on the measured value (response time in ms for probes);
  /// 0 = not used.
  double warningThreshold = 0;
  double criticalThreshold = 0;
  ThresholdOperator thresholdOperator = ThresholdOperator.greaterThan;

  /// Channels notified when the check turns warning / critical.
  NotificationChannelId[] channelIds;

  // ── runtime state (maintained by the service) ──────────────────────────
  CheckStatus lastStatus = CheckStatus.unknown;
  string lastMessage;
  long lastRunAt;
  int lastResponseTimeMs;
  int consecutiveFailures;

  /// Can the service execute this check itself?
  bool isProbeable() const pure nothrow @nogc {
    return checkType == CheckType.availability || checkType == CheckType.customHttp;
  }

  bool isDue(long now) const pure nothrow @nogc {
    return isEnabled && isProbeable && lastRunAt + intervalSeconds * 1000L <= now;
  }
}
