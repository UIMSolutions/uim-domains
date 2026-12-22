/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Business validation of all aggregates.
///
/// `validationErrors(x)` returns the list of violated rules; `ensureValid(x)`
/// throws a ValidationException when the list is not empty.
module uim.domains.monitoring.services.validators;

import std.algorithm : all, canFind, startsWith;
import std.array : join;
import std.math : isFinite;
import std.regex : ctRegex, matchFirst;
import std.string : strip, toUpper;
import uim.domains.monitoring.entities;
import uim.domains.monitoring.enumerations;
import uim.domains.monitoring.exceptions;
import uim.domains.monitoring.types;

@safe:

enum size_t maxNameLength = 120;
enum size_t maxLabels = 32;

void ensureValid(T)(const auto ref T value) {
  auto errors = validationErrors(value);
  if (errors.length > 0)
    throw new ValidationException(errors);
}

private void requireEnum(E)(ref string[] errors, E value, string field) {
  if (!isMember!E(cast(string) value))
    errors ~= field ~ " must be one of: " ~ memberValues!E.join(", ");
}

private void requireName(ref string[] errors, string name, string what = "name") {
  if (name.strip.length == 0)
    errors ~= what ~ " is required";
  else if (name.length > maxNameLength)
    errors ~= what ~ " must not exceed 120 characters";
}

private void requireFinite(ref string[] errors, double value, string field) {
  if (!isFinite(value))
    errors ~= field ~ " must be a finite number";
}

bool isHttpUrl(string url) pure {
  return url.startsWith("https://") || url.startsWith("http://");
}

/// Technical metric names: letters, digits and . _ - : (e.g. "http.response_time").
bool isMetricName(string name) @trusted {
  return name.length > 0 && name.length <= maxNameLength && !matchFirst(name, ctRegex!(`^[A-Za-z0-9_.:-]+$`)).empty;
}

string[] validationErrors(const ref MonitoredResource r) {
  string[] errors;
  requireName(errors, r.name);
  requireEnum(errors, r.resourceType, "resourceType");
  requireEnum(errors, r.state, "state");
  if (r.url.length > 0 && !isHttpUrl(r.url))
    errors ~= "url must be an http(s) URL";
  if (r.instanceCount < 0)
    errors ~= "instanceCount must not be negative";
  return errors;
}

string[] validationErrors(const ref MetricDefinition d) {
  string[] errors;
  if (!isMetricName(d.name))
    errors ~= "name is required and may only contain letters, digits and . _ - :";
  requireEnum(errors, d.category, "category");
  requireEnum(errors, d.unit, "unit");
  requireEnum(errors, d.aggregation, "aggregation");
  return errors;
}

string[] validationErrors(const ref Metric m) {
  string[] errors;
  if (!m.tenantId.isAssigned)
    errors ~= "tenantId is required";
  if (!m.resourceId.isAssigned)
    errors ~= "resourceId is required";
  if (!isMetricName(m.name))
    errors ~= "name is required and may only contain letters, digits and . _ - :";
  requireFinite(errors, m.value, "value");
  if (m.timestamp <= 0)
    errors ~= "timestamp must be positive";
  if (m.labels.length > maxLabels)
    errors ~= "at most 32 labels are allowed";
  requireEnum(errors, m.unit, "unit");
  requireEnum(errors, m.category, "category");
  return errors;
}

string[] validationErrors(const ref HealthCheck c) {
  string[] errors;
  requireName(errors, c.name);
  if (!c.resourceId.isAssigned)
    errors ~= "resourceId is required";
  requireEnum(errors, c.checkType, "checkType");
  requireEnum(errors, c.thresholdOperator, "thresholdOperator");
  if (c.intervalSeconds < 10 || c.intervalSeconds > 86_400)
    errors ~= "intervalSeconds must be between 10 and 86400";
  if (!["GET", "HEAD"].canFind(c.httpMethod.toUpper))
    errors ~= "httpMethod must be GET or HEAD";
  requireFinite(errors, c.warningThreshold, "warningThreshold");
  requireFinite(errors, c.criticalThreshold, "criticalThreshold");
  final switch (c.checkType) {
  case CheckType.availability:
  case CheckType.customHttp:
  case CheckType.certificate:
    if (!isHttpUrl(c.url))
      errors ~= "url must be an http(s) URL for " ~ cast(string) c.checkType ~ " checks";
    break;
  case CheckType.jmx:
    if (c.mbeanName.strip.length == 0 || c.mbeanAttribute.strip.length == 0)
      errors ~= "mbeanName and mbeanAttribute are required for jmx checks";
    break;
  case CheckType.process:
  case CheckType.database:
    break;
  }
  return errors;
}

string[] validationErrors(const ref HealthCheckResult r) {
  string[] errors;
  if (!r.checkId.isAssigned)
    errors ~= "checkId is required";
  requireEnum(errors, r.status, "status");
  requireFinite(errors, r.value, "value");
  if (r.message.length > 4096)
    errors ~= "message must not exceed 4096 characters";
  return errors;
}

string[] validationErrors(const ref AlertRule r) {
  string[] errors;
  requireName(errors, r.name);
  if (!isMetricName(r.metricName))
    errors ~= "metricName is required and may only contain letters, digits and . _ - :";
  requireEnum(errors, r.operator_, "operator_");
  requireEnum(errors, r.aggregation, "aggregation");
  requireFinite(errors, r.warningThreshold, "warningThreshold");
  requireFinite(errors, r.criticalThreshold, "criticalThreshold");
  if (!r.warningEnabled && !r.criticalEnabled)
    errors ~= "at least one of warningEnabled / criticalEnabled must be true";
  if (r.evaluationPeriodSeconds < 10 || r.evaluationPeriodSeconds > 86_400)
    errors ~= "evaluationPeriodSeconds must be between 10 and 86400";
  if (r.consecutiveBreaches < 1 || r.consecutiveBreaches > 100)
    errors ~= "consecutiveBreaches must be between 1 and 100";
  return errors;
}

string[] validationErrors(const ref NotificationChannel c) {
  string[] errors;
  requireName(errors, c.name);
  requireEnum(errors, c.channelType, "channelType");
  requireEnum(errors, c.state, "state");
  requireEnum(errors, c.minSeverity, "minSeverity");
  final switch (c.channelType) {
  case ChannelType.email:
    if (c.emailRecipients.length == 0)
      errors ~= "emailRecipients is required for email channels";
    if (!c.emailRecipients.all!(r => r.canFind('@')))
      errors ~= "emailRecipients must be e-mail addresses";
    break;
  case ChannelType.webhook:
  case ChannelType.slack:
    if (!isHttpUrl(c.url))
      errors ~= "url must be an http(s) URL";
    break;
  }
  return errors;
}

string[] validationErrors(const ref User u) {
  string[] errors;
  requireName(errors, u.userName, "userName");
  if (u.userName.length > 0 && !matchFirst(u.userName, ctRegex!(`^[A-Za-z0-9._@-]+$`)))
    errors ~= "userName may only contain letters, digits and . _ @ -";
  if (u.email.length > 0 && !u.email.canFind('@'))
    errors ~= "email is not valid";
  if (u.roles.length == 0)
    errors ~= "at least one role is required";
  foreach (r; u.roles)
    requireEnum(errors, r, "role");
  return errors;
}

///
unittest {
  Metric m;
  assert(validationErrors(m).length >= 3);
  m.tenantId = TenantId("t");
  m.resourceId = MonitoredResourceId("r");
  m.name = "cpu.usage";
  m.timestamp = 1;
  assert(validationErrors(m).length == 0);
  m.value = double.nan;
  assert(validationErrors(m).length == 1);
  m.value = 1;
  m.name = "cpu usage!";
  assert(validationErrors(m).length == 1);

  HealthCheck c;
  c.name = "ping";
  c.resourceId = MonitoredResourceId("r");
  c.url = "ftp://x";
  assert(validationErrors(c).length == 1);
  c.url = "https://example.com/health";
  assert(validationErrors(c).length == 0);
  c.intervalSeconds = 5;
  assert(validationErrors(c).length == 1);

  AlertRule r;
  r.name = "cpu";
  r.metricName = "cpu.usage";
  assert(validationErrors(r).length == 0);
  r.warningEnabled = r.criticalEnabled = false;
  assert(validationErrors(r).length == 1);

  NotificationChannel ch;
  ch.name = "hook";
  ch.channelType = ChannelType.webhook;
  ch.url = "ftp://x";
  bool thrown;
  try ensureValid(ch); catch (ValidationException ex) thrown = ex.errors.length == 1;
  assert(thrown);
}
