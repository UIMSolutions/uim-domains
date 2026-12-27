/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Time values. Entities store std time (hnsecs since 0001-01-01 UTC);
/// 0 means "not set".
module uim.domains.events.types.time;

import uim.domains.events;

mixin(ShowModule!());

@safe:

enum long hnsecsPerSecondL = 10_000_000;
enum long hnsecsPerDayL = 86_400L * hnsecsPerSecondL;

long nowStdTime() @trusted {
  return Clock.currStdTime();
}

/// std time → SysTime (UTC) of the entity audit fields; SysTime.init for 0.
SysTime toSysTime(long stdTime) @trusted {
  return stdTime <= 0 ? SysTime.init : SysTime(stdTime, UTC());
}

/// SysTime of the entity audit fields → std time (0 for SysTime.init).
long toStdTime(in SysTime time) @trusted {
  return time.stdTime;
}

/// std time + seconds (negative: back)
long plusSeconds(long stdTime, long seconds) pure {
  return stdTime + seconds * hnsecsPerSecondL;
}

/// std time + days (negative: back)
long plusDays(long stdTime, long days) pure {
  return stdTime + days * hnsecsPerDayL;
}

/// ISO 8601 date ("2026-01-31") or date-time ("2026-01-31T10:00:00Z") →
/// std time (UTC); 0 for "". Throws invalid on garbage.
long parseIsoTime(string text, string field = "date") @trusted {
  auto t = text.strip;
  if (t.length == 0)
    return 0;
  try {
    if (t.length == 10)
      return SysTime(Date.fromISOExtString(t), UTC()).stdTime;
    return SysTime.fromISOExtString(t).toUTC.stdTime;
  } catch (Exception) {
    throw EventMeshException.invalid("error.invalidDate", "@field." ~ field, text);
  }
}

/// std time → ISO 8601 (UTC, seconds), "" for 0.
string isoTimeText(long stdTime) @trusted {
  if (stdTime <= 0)
    return "";
  return SysTime(stdTime - stdTime % hnsecsPerSecondL, UTC()).toISOExtString;
}

/// std time → ISO date ("2026-01-31"), "" for 0.
string isoDateText(long stdTime) @trusted {
  if (stdTime <= 0)
    return "";
  return SysTime(stdTime, UTC()).toISOExtString[0 .. 10];
}

///
unittest {
  auto t = parseIsoTime("2026-01-02T03:04:05Z");
  assert(isoTimeText(t) == "2026-01-02T03:04:05Z" && isoDateText(t) == "2026-01-02");
  assert(isoTimeText(plusDays(parseIsoTime("2026-12-31"), 1)) == "2027-01-01T00:00:00Z");
  assert(parseIsoTime("") == 0 && isoTimeText(0) == "");
  assert(failsWith(EventMeshErrorKind.invalid, () { parseIsoTime("31.01.2026"); }));
}
