/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.entities.log_entry;

import uim.domains.logging.entities.base;
import uim.domains.logging.enumerations;
import uim.domains.logging.types;
import uim.domains.common.logentries.id;
import uim.domains.domain.types.ids.user;
import uim.domains.domain.types.ids.tenant;

@safe:

/// A single structured log record.
struct LogEntry {
  mixin TenantScoped!LogEntryId;

  LogStreamId streamId;
  /// When the event happened (epoch millis, set by the producer or on ingest).
  long timestamp;
  LogLevel level = LogLevel.info;
  string source;
  string message;
  string[string] attributes;
  TraceId traceId;
  SpanId spanId;
  string requestId;
  string correlationId;
  string componentName;
  string spaceName;
  string orgName;
  string resourceType;
  string resourceId;
  string[] tags;
}
