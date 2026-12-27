/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.enumerations.metrics;

@safe:

enum MetricCategory : string {
  cpu = "cpu",
  memory = "memory",
  disk = "disk",
  network = "network",
  requests = "requests",
  responseTime = "responseTime",
  availability = "availability",
  jmx = "jmx",
  database = "database",
  certificate = "certificate",
  custom = "custom",
}

enum MetricUnit : string {
  percent = "percent",
  bytes_ = "bytes",
  kilobytes = "kilobytes",
  megabytes = "megabytes",
  gigabytes = "gigabytes",
  milliseconds = "milliseconds",
  seconds = "seconds",
  count = "count",
  countPerSecond = "countPerSecond",
  boolean_ = "boolean",
  none = "none",
}

/// How the data points of an evaluation window are reduced to one value.
enum AggregationMethod : string {
  average = "average",
  sum = "sum",
  min = "min",
  max = "max",
  last = "last",
  count = "count",
}
