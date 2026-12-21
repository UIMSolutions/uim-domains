/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Typed identifiers (value objects).
///
/// Every id is a thin wrapper around a string. `toString` / `fromString`
/// make them serialize as plain JSON strings.
module uim.domains.logging.types.ids;

@safe:

mixin template StringId() {
  string value;

  bool isEmpty() const pure nothrow @nogc {
    return value.length == 0;
  }

  string toString() const pure nothrow @nogc {
    return value;
  }

  static typeof(this) fromString(string s) pure nothrow @nogc {
    return typeof(this)(s);
  }
}

struct TenantId { mixin StringId; }
struct UserId { mixin StringId; }
struct LogEntryId { mixin StringId; }
struct LogStreamId { mixin StringId; }
struct TraceId { mixin StringId; }
struct SpanId { mixin StringId; }
struct DashboardId { mixin StringId; }
struct RetentionPolicyId { mixin StringId; }
struct AlertRuleId { mixin StringId; }
struct AlertId { mixin StringId; }
struct NotificationChannelId { mixin StringId; }
struct PipelineId { mixin StringId; }
struct RefreshTokenId { mixin StringId; }

/// Generate a new random identifier (UUID v4).
string newId() @trusted {
  import std.uuid : randomUUID;

  return randomUUID().toString();
}

///
unittest {
  auto id = LogEntryId("abc");
  assert(!id.isEmpty && id.toString == "abc");
  assert(LogEntryId.fromString("x") == LogEntryId("x"));
  assert(TenantId.init.isEmpty);
  assert(newId().length == 36 && newId() != newId());
}
