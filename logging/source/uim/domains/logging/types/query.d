/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Query value objects.
module uim.domains.logging.types.query;

import uim.domains.logging.types.ids;
import uim.domains.logging.enumerations.level;

@safe:

/// Combined log filter. All set criteria are AND-ed.
struct LogQuery {
  /// Case-insensitive full-text search in message, source and component.
  string text;
  /// Minimum severity (e.g. "warning" also returns error and fatal).
  LogLevel minLevel = LogLevel.trace;
  /// Only this exact level (overrides minLevel when set).
  string exactLevel;
  LogStreamId streamId = LogStreamId(NULLID);
  TraceId traceId = LogStreamId(NULLID);
  string correlationId;
  string source;
  string componentName;
  string tag;
  long fromTime;
  long toTime;
  /// Paging.
  size_t offset;
  size_t limit = 100;
  /// Newest first (default) or oldest first.
  bool ascending;
}

/// One page of results plus the total number of matches.
struct Page(T) {
  T[] items;
  size_t total;
}
