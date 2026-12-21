/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.services.retention_evaluator;

import uim.domains.logging.entities;
import uim.domains.logging.enumerations;
import uim.domains.logging.types;

@safe:

struct RetentionEvaluator {
  /// Entries older than the returned timestamp (epoch millis) are expired.
  static long cutoff(int retentionDays, long now) pure nothrow @nogc {
    return now - retentionDays * millisPerDay;
  }

  /// Effective retention (days) for `dataType`: the shortest active policy
  /// that covers it, or `fallbackDays` if none does.
  static int effectiveDays(const RetentionPolicy[] policies, DataType dataType, int fallbackDays) pure {
    int days = 0;
    foreach (p; policies) {
      if (!p.isActive || (p.dataType != dataType && p.dataType != DataType.all))
        continue;
      if (days == 0 || p.retentionDays < days)
        days = p.retentionDays;
    }
    return days > 0 ? days : fallbackDays;
  }
}

///
unittest {
  assert(RetentionEvaluator.cutoff(1, millisPerDay * 3) == millisPerDay * 2);
  RetentionPolicy a, b;
  a.dataType = DataType.all;
  a.retentionDays = 30;
  b.dataType = DataType.logs;
  b.retentionDays = 7;
  assert(RetentionEvaluator.effectiveDays([a, b], DataType.logs, 90) == 7);
  assert(RetentionEvaluator.effectiveDays([a, b], DataType.traces, 90) == 30);
  assert(RetentionEvaluator.effectiveDays([], DataType.traces, 90) == 90);
}
