/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Typed identifiers (value objects).
///
/// Reuse shared tenant/user identities and Foundation nominal string IDs.
/// Domain-specific tags preserve type separation.
module uim.domains.logging.types.ids;

public import uim.domain : TenantId, UserId;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

@safe:



alias LogEntryId = StringId!"logging.LogEntry";
alias LogStreamId = StringId!"logging.LogStream";
alias TraceId = StringId!"logging.Trace";
alias SpanId = StringId!"logging.Span";
alias DashboardId = StringId!"logging.Dashboard";
alias RetentionPolicyId = StringId!"logging.RetentionPolicy";
alias AlertRuleId = StringId!"logging.AlertRule";
alias AlertId = StringId!"logging.Alert";
alias NotificationChannelId = StringId!"logging.NotificationChannel";
alias PipelineId = StringId!"logging.Pipeline";
alias RefreshTokenId = StringId!"logging.RefreshToken";

/// Generate a new random identifier (UUID v4).
string newId() @trusted {
  import std.uuid : randomUUID;

  return randomUUID().toString();
}

///
unittest {
  auto id = LogEntryId("abc");
  assert(id.isAssigned && id.toString == "abc");
  assert(LogEntryId.parse("x") == LogEntryId("x"));
  assert(!TenantId.init.isAssigned);
  static assert(!is(LogEntryId == TraceId));
  assert(LogEntryId.fromValue("000123").value == "000123");
  assert(newId().length == 36 && newId() != newId());
}
