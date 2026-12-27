/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Time value helpers. All timestamps are Unix epoch milliseconds (UTC).
module uim.domains.monitoring.types.time;

@safe:

enum long millisPerSecond = 1_000;
enum long millisPerMinute = 60 * millisPerSecond;
enum long millisPerDay = 24 * 60 * millisPerMinute;

/// Current time in Unix epoch milliseconds.
long nowMillis() {
  import std.datetime.systime : Clock;

  // hnsecs since 0001-01-01 → milliseconds since 1970-01-01
  return (Clock.currStdTime - 621_355_968_000_000_000L) / 10_000;
}

/// ISO-8601 representation (used by OData / UI).
string isoTimestamp(long epochMillis) @trusted {
  import std.datetime.systime : SysTime;
  import std.datetime.timezone : UTC;
  import core.time : msecs;

  auto t = SysTime.fromUnixTime(epochMillis / 1000, UTC()) + msecs(epochMillis % 1000);
  return t.toISOExtString;
}

///
unittest {
  assert(nowMillis() > 1_700_000_000_000);
  assert(isoTimestamp(0) == "1970-01-01T00:00:00Z");
  assert(isoTimestamp(1_500) == "1970-01-01T00:00:01.5Z");
}
