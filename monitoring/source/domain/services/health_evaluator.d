/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Evaluation of probe responses and derivation of resource health (pure functions).
module uim.domains.monitoring.services.health_evaluator;

import std.algorithm : canFind, splitter;
import std.conv : to;
import std.string : indexOf, strip, toLower;
import uim.domains.monitoring.entities;
import uim.domains.monitoring.enumerations;
import uim.domains.monitoring.services.threshold_evaluator;

@safe:

/// Raw outcome of an HTTP probe.
struct ProbeOutcome {
  /// false if the endpoint could not be reached (DNS, connect, timeout, TLS)
  bool reached;
  int statusCode;
  int responseTimeMs;
  string body;
  string error;
}

struct HealthEvaluator {
  /// Does `status` satisfy the expected status specification?
  /// "" → 200–399; "200" exact; "2xx" class; "200,204" list (entries may be classes).
  static bool statusMatches(string expected, int status) pure {
    auto spec = expected.strip;
    if (spec.length == 0)
      return status >= 200 && status < 400;
    foreach (part; spec.splitter(',')) {
      auto p = part.strip.toLower;
      if (p.length == 3 && p[1 .. $] == "xx" && p[0] >= '1' && p[0] <= '5') {
        if (status / 100 == p[0] - '0')
          return true;
      } else {
        try {
          if (p.to!int == status)
            return true;
        } catch (Exception) {
        }
      }
    }
    return false;
  }

  /// Status of a probed check.
  static CheckStatus evaluate()(const auto ref HealthCheck check, const auto ref ProbeOutcome o, out string message) {
    import std.format : format;

    if (!o.reached) {
      message = "Unreachable: " ~ o.error;
      return CheckStatus.critical;
    }
    if (!statusMatches(check.expectedStatus, o.statusCode)) {
      message = format("Unexpected HTTP status %d (expected %s)", o.statusCode,
          check.expectedStatus.length > 0 ? check.expectedStatus : "2xx/3xx");
      return CheckStatus.critical;
    }
    if (check.checkType == CheckType.customHttp && check.expectedResponseContains.length > 0
        && o.body.indexOf(check.expectedResponseContains) < 0) {
      message = "Response does not contain '" ~ check.expectedResponseContains ~ "'";
      return CheckStatus.critical;
    }
    return evaluateValue(check, o.responseTimeMs, format("HTTP %d in %d ms", o.statusCode, o.responseTimeMs), message);
  }

  /// Apply the check thresholds (0 = unused) to a measured value.
  static CheckStatus evaluateValue(const ref HealthCheck check, double value, string okMessage, out string message) {
    import std.format : format;

    auto op = check.thresholdOperator;
    if (check.criticalThreshold != 0 && ThresholdEvaluator.breaches(value, check.criticalThreshold, op)) {
      message = format("%s — critical threshold %s %.0f", okMessage, ThresholdEvaluator.symbol(op), check.criticalThreshold);
      return CheckStatus.critical;
    }
    if (check.warningThreshold != 0 && ThresholdEvaluator.breaches(value, check.warningThreshold, op)) {
      message = format("%s — warning threshold %s %.0f", okMessage, ThresholdEvaluator.symbol(op), check.warningThreshold);
      return CheckStatus.warning;
    }
    message = okMessage;
    return CheckStatus.ok;
  }

  /// Worst status (critical > warning > unknown > ok); disabled is ignored.
  /// No relevant status → unknown.
  static CheckStatus worst(const CheckStatus[] statuses) pure nothrow @nogc {
    int rank(CheckStatus s) {
      final switch (s) {
      case CheckStatus.ok: return 1;
      case CheckStatus.unknown: return 2;
      case CheckStatus.warning: return 3;
      case CheckStatus.critical: return 4;
      case CheckStatus.disabled: return 0;
      }
    }

    CheckStatus result = CheckStatus.unknown;
    int best = 0;
    foreach (s; statuses)
      if (rank(s) > best) {
        best = rank(s);
        result = s;
      }
    return result;
  }

  static bool isFailing(CheckStatus s) pure nothrow @nogc {
    return s == CheckStatus.warning || s == CheckStatus.critical;
  }
}

///
unittest {
  assert(HealthEvaluator.statusMatches("", 204) && HealthEvaluator.statusMatches("", 302));
  assert(!HealthEvaluator.statusMatches("", 500));
  assert(HealthEvaluator.statusMatches("2xx", 201) && !HealthEvaluator.statusMatches("2xx", 301));
  assert(HealthEvaluator.statusMatches("200, 204", 204) && !HealthEvaluator.statusMatches("200", 204));
  assert(HealthEvaluator.statusMatches("401,5xx", 503));

  HealthCheck c;
  c.checkType = CheckType.customHttp;
  c.expectedResponseContains = "UP";
  c.warningThreshold = 500;
  c.criticalThreshold = 2000;
  string msg;
  assert(HealthEvaluator.evaluate(c, ProbeOutcome(false, 0, 0, "", "timeout"), msg) == CheckStatus.critical);
  assert(HealthEvaluator.evaluate(c, ProbeOutcome(true, 503, 10, "UP"), msg) == CheckStatus.critical);
  assert(HealthEvaluator.evaluate(c, ProbeOutcome(true, 200, 10, "DOWN"), msg) == CheckStatus.critical);
  assert(HealthEvaluator.evaluate(c, ProbeOutcome(true, 200, 10, `{"status":"UP"}`), msg) == CheckStatus.ok);
  assert(HealthEvaluator.evaluate(c, ProbeOutcome(true, 200, 900, "UP"), msg) == CheckStatus.warning);
  assert(HealthEvaluator.evaluate(c, ProbeOutcome(true, 200, 2500, "UP"), msg) == CheckStatus.critical);

  assert(HealthEvaluator.worst([CheckStatus.ok, CheckStatus.warning, CheckStatus.disabled]) == CheckStatus.warning);
  assert(HealthEvaluator.worst([CheckStatus.ok, CheckStatus.ok]) == CheckStatus.ok);
  assert(HealthEvaluator.worst([CheckStatus.disabled]) == CheckStatus.unknown);
  assert(HealthEvaluator.worst(null) == CheckStatus.unknown);
}
