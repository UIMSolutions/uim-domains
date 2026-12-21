/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Helpers for the string based enumerations of the domain.
///
/// All business enumerations are string enums so that they serialize to
/// readable JSON values. These helpers validate and parse raw input.
module uim.domains.monitoring.enumerations.helpers;

@safe:

/// True if `raw` is the value of one of the members of `E` (case-insensitive).
bool isMember(E)(string raw) pure {
  import std.traits : EnumMembers;
  import std.uni : sicmp;

  static foreach (m; EnumMembers!E)
    if (sicmp(cast(string) m, raw) == 0)
      return true;
  return false;
}

/// Parse `raw` into `E` (case-insensitive), returning `fallback` if unknown.
E parseMember(E)(string raw, E fallback) pure {
  import std.traits : EnumMembers;
  import std.uni : sicmp;

  static foreach (m; EnumMembers!E)
    if (sicmp(cast(string) m, raw) == 0)
      return m;
  return fallback;
}

/// All member values of `E` (for error messages / UI value helps).
string[] memberValues(E)() pure {
  import std.traits : EnumMembers;

  string[] values;
  static foreach (m; EnumMembers!E)
    values ~= cast(string) m;
  return values;
}
