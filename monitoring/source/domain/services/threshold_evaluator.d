/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Threshold comparison and aggregation of metric values (pure functions).
module uim.domains.monitoring.services.threshold_evaluator;

import std.format : format;
import uim.domains.monitoring.entities;
import uim.domains.monitoring.enumerations;

@safe:

struct Evaluation {
  bool breached;
  AlertSeverity severity = AlertSeverity.info;
  double value = 0;
  double threshold = 0;
  string message;
}

struct ThresholdEvaluator {
  static bool breaches(double value, double threshold, ThresholdOperator op) pure nothrow @nogc {
    final switch (op) {
    case ThresholdOperator.greaterThan: return value > threshold;
    case ThresholdOperator.greaterOrEqual: return value >= threshold;
    case ThresholdOperator.lessThan: return value < threshold;
    case ThresholdOperator.lessOrEqual: return value <= threshold;
    case ThresholdOperator.equal: return value == threshold;
    case ThresholdOperator.notEqual: return value != threshold;
    }
  }

  static string symbol(ThresholdOperator op) pure nothrow @nogc {
    final switch (op) {
    case ThresholdOperator.greaterThan: return ">";
    case ThresholdOperator.greaterOrEqual: return ">=";
    case ThresholdOperator.lessThan: return "<";
    case ThresholdOperator.lessOrEqual: return "<=";
    case ThresholdOperator.equal: return "==";
    case ThresholdOperator.notEqual: return "!=";
    }
  }

  /// Reduce `values` (in time order) with `method`. Empty input → 0.
  static double aggregate(const double[] values, AggregationMethod method) pure nothrow @nogc {
    if (values.length == 0)
      return 0;
    final switch (method) {
    case AggregationMethod.count:
      return cast(double) values.length;
    case AggregationMethod.last:
      return values[$ - 1];
    case AggregationMethod.min: {
        double m = values[0];
        foreach (v; values)
          if (v < m) m = v;
        return m;
      }
    case AggregationMethod.max: {
        double m = values[0];
        foreach (v; values)
          if (v > m) m = v;
        return m;
      }
    case AggregationMethod.sum:
    case AggregationMethod.average: {
        double s = 0;
        foreach (v; values)
          s += v;
        return method == AggregationMethod.sum ? s : s / cast(double) values.length;
      }
    }
  }

  /// Compare an aggregated value against the rule: critical first, then warning.
  static Evaluation evaluate(double value, const ref AlertRule rule) {
    Evaluation e;
    e.value = value;
    void hit(AlertSeverity severity, double threshold, string label) {
      e.breached = true;
      e.severity = severity;
      e.threshold = threshold;
      e.message = format("%s: %s %s(%s) = %.2f %s %.2f", label, rule.name, cast(string) rule.aggregation,
          rule.metricName, value, symbol(rule.operator_), threshold);
    }

    if (rule.criticalEnabled && breaches(value, rule.criticalThreshold, rule.operator_))
      hit(AlertSeverity.critical, rule.criticalThreshold, "Critical");
    else if (rule.warningEnabled && breaches(value, rule.warningThreshold, rule.operator_))
      hit(AlertSeverity.warning, rule.warningThreshold, "Warning");
    return e;
  }
}

///
unittest {
  assert(ThresholdEvaluator.breaches(5, 4, ThresholdOperator.greaterThan));
  assert(!ThresholdEvaluator.breaches(4, 4, ThresholdOperator.greaterThan));
  assert(ThresholdEvaluator.breaches(4, 4, ThresholdOperator.greaterOrEqual));
  assert(ThresholdEvaluator.breaches(0, 0, ThresholdOperator.equal), "0 is a valid threshold");

  double[] v = [1, 5, 3];
  assert(ThresholdEvaluator.aggregate(v, AggregationMethod.average) == 3);
  assert(ThresholdEvaluator.aggregate(v, AggregationMethod.max) == 5);
  assert(ThresholdEvaluator.aggregate(v, AggregationMethod.min) == 1);
  assert(ThresholdEvaluator.aggregate(v, AggregationMethod.sum) == 9);
  assert(ThresholdEvaluator.aggregate(v, AggregationMethod.last) == 3);
  assert(ThresholdEvaluator.aggregate(v, AggregationMethod.count) == 3);
  assert(ThresholdEvaluator.aggregate(null, AggregationMethod.max) == 0);

  AlertRule r;
  r.name = "CPU";
  r.metricName = "cpu.usage";
  r.warningThreshold = 70;
  r.criticalThreshold = 90;
  assert(!ThresholdEvaluator.evaluate(50, r).breached);
  assert(ThresholdEvaluator.evaluate(75, r).severity == AlertSeverity.warning);
  auto c = ThresholdEvaluator.evaluate(95, r);
  assert(c.breached && c.severity == AlertSeverity.critical && c.threshold == 90);
  r.criticalEnabled = false;
  assert(ThresholdEvaluator.evaluate(95, r).severity == AlertSeverity.warning);
}
