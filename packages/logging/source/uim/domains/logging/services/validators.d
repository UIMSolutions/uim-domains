/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Business validation of all aggregates.
///
/// `validationErrors(x)` returns the list of violated rules; `ensureValid(x)`
/// throws a ValidationException when the list is not empty.
module uim.domains.logging.services.validators;

import std.algorithm : all, any, canFind, startsWith;
import std.array : join;
import std.string : strip;
import uim.domains.logging.entities;
import uim.domains.logging.enumerations;
import uim.domains.logging.exceptions;
import uim.domains.logging.types;

@safe:

enum size_t maxMessageLength = 64 * 1024;
enum size_t maxAttributes = 64;
enum size_t maxNameLength = 120;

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

private bool isHttpUrl(string url) pure {
  return url.startsWith("https://") || url.startsWith("http://");
}

string[] validationErrors(const ref LogEntry e) {
  string[] errors;
  if (!e.tenantId.isAssigned)
    errors ~= "tenantId is required";
  if (e.message.strip.length == 0)
    errors ~= "message is required";
  if (e.message.length > maxMessageLength)
    errors ~= "message must not exceed 64 KiB";
  if (e.timestamp <= 0)
    errors ~= "timestamp must be positive";
  if (e.attributes.length > maxAttributes)
    errors ~= "at most 64 attributes are allowed";
  requireEnum(errors, e.level, "level");
  return errors;
}

string[] validationErrors(const ref Span s) {
  string[] errors;
  if (!s.traceId.isAssigned)
    errors ~= "traceId is required";
  if (s.operationName.strip.length == 0)
    errors ~= "operationName is required";
  if (s.endTime > 0 && s.endTime < s.startTime)
    errors ~= "endTime must not be before startTime";
  requireEnum(errors, s.status, "status");
  requireEnum(errors, s.kind, "kind");
  return errors;
}

string[] validationErrors(const ref LogStream s) {
  string[] errors;
  requireName(errors, s.name);
  requireEnum(errors, s.sourceType, "sourceType");
  return errors;
}

string[] validationErrors(const ref Dashboard d) {
  string[] errors;
  requireName(errors, d.name);
  foreach (p; d.panels) {
    requireEnum(errors, p.panelType, "panelType");
    if (p.width < 1 || p.width > 12)
      errors ~= "panel width must be between 1 and 12";
    if (p.height < 1)
      errors ~= "panel height must be positive";
  }
  return errors;
}

string[] validationErrors(const ref RetentionPolicy p) {
  string[] errors;
  requireName(errors, p.name);
  requireEnum(errors, p.dataType, "dataType");
  if (p.retentionDays < 1 || p.retentionDays > 3650)
    errors ~= "retentionDays must be between 1 and 3650";
  return errors;
}

string[] validationErrors(const ref AlertRule r) {
  string[] errors;
  requireName(errors, r.name);
  requireEnum(errors, r.condition, "condition");
  requireEnum(errors, r.thresholdOperator, "thresholdOperator");
  requireEnum(errors, r.severity, "severity");
  requireEnum(errors, r.minLevel, "minLevel");
  if (r.condition != AlertCondition.threshold && r.pattern.length == 0)
    errors ~= "pattern is required for condition '" ~ cast(string) r.condition ~ "'";
  if (r.condition == AlertCondition.regex && r.pattern.length > 0) {
    auto problem = regexProblem(r.pattern);
    if (problem.length > 0)
      errors ~= "pattern is not a valid regular expression: " ~ problem;
  }
  if (r.evaluationWindowSeconds < 10 || r.evaluationWindowSeconds > 86_400)
    errors ~= "evaluationWindowSeconds must be between 10 and 86400";
  return errors;
}

string[] validationErrors(const ref NotificationChannel c) {
  string[] errors;
  requireName(errors, c.name);
  requireEnum(errors, c.channelType, "channelType");
  requireEnum(errors, c.state, "state");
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

string[] validationErrors(const ref Pipeline p) {
  string[] errors;
  requireName(errors, p.name);
  requireEnum(errors, p.sourceType, "sourceType");
  requireEnum(errors, p.format, "format");
  foreach (proc; p.processors) {
    requireEnum(errors, proc.type, "processor type");
    if (proc.type == ProcessorType.redact && proc.config.length > 0) {
      auto problem = regexProblem(proc.config);
      if (problem.length > 0)
        errors ~= "redact processor '" ~ proc.name ~ "': invalid regex: " ~ problem;
    }
  }
  return errors;
}

string[] validationErrors(const ref User u) {
  import std.regex : ctRegex, matchFirst;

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

/// Empty string if `pattern` compiles, otherwise the compiler message.
string regexProblem(string pattern) @trusted {
  import std.regex : regex;

  try {
    cast(void) regex(pattern);
    return "";
  } catch (Exception e) {
    return e.msg;
  }
}

///
unittest {
  LogEntry e;
  assert(validationErrors(e).length >= 3);
  e.tenantId = typeof(e.tenantId)("t");
  e.message = "hi";
  e.timestamp = 1;
  assert(validationErrors(e).length == 0);
  e.level = cast(LogLevel) "nonsense";
  assert(validationErrors(e).length == 1);

  AlertRule r;
  r.name = "r";
  r.condition = AlertCondition.regex;
  r.pattern = "([unclosed";
  assert(validationErrors(r).length == 1);
  r.pattern = "time(out|d out)";
  assert(validationErrors(r).length == 0);

  NotificationChannel c;
  c.name = "hook";
  c.channelType = ChannelType.webhook;
  c.url = "ftp://x";
  assert(validationErrors(c).length == 1);

  bool thrown;
  try ensureValid(c); catch (ValidationException ex) thrown = ex.errors.length == 1;
  assert(thrown);
}
