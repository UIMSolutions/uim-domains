/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Query value objects.
module uim.domains.monitoring.types.query;

import uim.domains.monitoring.types.ids;

@safe:

/// Filter for metric data points. All set criteria are AND-ed.
struct MetricQuery {
  MonitoredResourceId resourceId;
  /// exact metric name, e.g. "cpu.usage"
  string name;
  /// epoch millis, inclusive (0 = open)
  long fromTime;
  long toTime;
  size_t offset;
  size_t limit = 500;
  /// Newest first (default) or oldest first.
  bool ascending;
}

/// One page of results plus the total number of matches.
struct Page(T) {
  T[] items;
  size_t total;
}

/// Aggregated values of one metric over a time window.
struct MetricSummary {
  string name;
  string resourceId;
  size_t count;
  double min = 0;
  double max = 0;
  double avg = 0;
  double sum = 0;
  double last = 0;
  long fromTime;
  long toTime;
}
