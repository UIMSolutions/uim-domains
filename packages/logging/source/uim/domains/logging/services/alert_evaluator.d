/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.services.alert_evaluator;

import std.regex : Regex, matchFirst, regex;
import std.uni : toLower;
import std.string : indexOf;
import std.algorithm : startsWith;
import uim.domains.logging.entities;
import uim.domains.logging.enumerations;

@safe:

/// Evaluates alert rules against log entries. Compiled regular expressions are
/// cached, so the evaluator should be long-lived (one per service).
class AlertEvaluator {
  private Regex!char[string] cache;

  /// Does `entry` match the pattern / filter part of `rule`?
  bool matches(const ref LogEntry entry, const ref AlertRule rule) @trusted {
    if (!rule.isEnabled)
      return false;
    if (rank(entry.level) < rank(rule.minLevel))
      return false;
    if (rule.streamId.isAssigned && rule.streamId != entry.streamId)
      return false;

    final switch (rule.condition) {
    case AlertCondition.contains:
      return fieldValue(entry, rule.field).toLower.indexOf(rule.pattern.toLower) >= 0;
    case AlertCondition.regex:
      return !matchFirst(fieldValue(entry, rule.field), compiled(rule.pattern)).empty;
    case AlertCondition.threshold:
      // threshold rules count entries that contain the (optional) pattern
      return rule.pattern.length == 0
        || fieldValue(entry, rule.field).toLower.indexOf(rule.pattern.toLower) >= 0;
    }
  }

  /// Is the number of matches within the window enough to raise an alert?
  static bool thresholdReached(const ref AlertRule rule, size_t matchesInWindow) pure {
    if (rule.condition != AlertCondition.threshold)
      return matchesInWindow > 0;
    auto n = cast(double) matchesInWindow;
    final switch (rule.thresholdOperator) {
    case ThresholdOperator.greaterThan: return n > rule.thresholdValue;
    case ThresholdOperator.greaterOrEqual: return n >= rule.thresholdValue;
    case ThresholdOperator.lessThan: return n < rule.thresholdValue;
    case ThresholdOperator.lessOrEqual: return n <= rule.thresholdValue;
    case ThresholdOperator.equal: return n == rule.thresholdValue;
    }
  }

  private Regex!char compiled(string pattern) @trusted {
    if (auto r = pattern in cache)
      return *r;
    if (cache.length > 512)
      cache = null;
    auto r = regex(pattern);
    cache[pattern] = r;
    return r;
  }

  static string fieldValue(const ref LogEntry entry, string field) pure {
    switch (field) {
    case "", "message": return entry.message;
    case "source": return entry.source;
    case "componentName": return entry.componentName;
    case "resourceType": return entry.resourceType;
    case "level": return cast(string) entry.level;
    default:
      if (field.startsWith("attributes.")) {
        if (auto v = field["attributes.".length .. $] in entry.attributes)
          return *v;
        return "";
      }
      return entry.message;
    }
  }
}

///
unittest {
  auto ev = new AlertEvaluator;
  LogEntry e;
  e.message = "Connection TIMEOUT after 30s";
  e.level = LogLevel.error;
  e.attributes = ["http.status": "503"];

  AlertRule r;
  r.pattern = "timeout";
  assert(ev.matches(e, r));

  r.condition = AlertCondition.regex;
  r.pattern = `after \d+s`;
  assert(ev.matches(e, r));

  r.field = "attributes.http.status";
  r.pattern = `^5\d\d$`;
  assert(ev.matches(e, r));

  r.minLevel = LogLevel.fatal;
  assert(!ev.matches(e, r));

  AlertRule t;
  t.condition = AlertCondition.threshold;
  t.thresholdValue = 2;
  assert(!AlertEvaluator.thresholdReached(t, 2));
  assert(AlertEvaluator.thresholdReached(t, 3));
}
