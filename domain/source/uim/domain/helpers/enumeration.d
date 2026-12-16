module uim.domain.helpers.enumeration;

/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Generic conversions between enum members and their external (JSON / OData /
/// CLI) representation. For string based enums the external value is the member
/// VALUE, otherwise the member NAME.
import std.traits : EnumMembers, OriginalType, Unqual;
import std.uni : sicmp;
import std.conv : to;
import uim.domain;

mixin(ShowModule!());

@safe:

/// External value of an enum member.
string enumToString(E)(E value) if (is(E == enum)) {
  static if (is(Unqual!(OriginalType!(Unqual!E)) == string))
    return cast(string) value;
  else
    return value.to!string;
}

/// All external values of an enum, in declaration order.
string[] enumToStrings(E)() if (is(E == enum)) {
  string[] result;
  foreach (m; EnumMembers!E)
    result ~= enumToString(m);
  return result;
}

/// Parse an external value (case-insensitive). Returns false if unknown.
bool tryParseEnum(E)(string text, out E result) if (is(E == enum)) {
  foreach (m; EnumMembers!E) {
    if (sicmp(enumToString(m), text) == 0) {
      result = m;
      return true;
    }
  }
  return false;
}

/// Parse an external value, falling back to a default for unknown input.
E parseEnum(E)(string text, E fallback) if (is(E == enum)) {
  E result;
  return tryParseEnum!E(text, result) ? result : fallback;
}

/// True if text is a known external value of E.
bool isenumToString(E)(string text) if (is(E == enum)) {
  E ignored;
  return tryParseEnum!E(text, ignored);
}
/// Regression coverage independent of downstream identity packages.
unittest {
  mixin(ShowTest!("enum conversion"));
  enum Status : string { active = "enabled", locked = "locked" }
  enum Level { low, high }
  const Status status = Status.active;
  assert(enumToString(status) == "enabled");
  assert(enumToString(Level.high) == "high");
  assert(enumToStrings!Status() == ["enabled", "locked"]);
  assert(parseEnum!Status("LOCKED", Status.active) == Status.locked);
  assert(parseEnum!Status("unknown", Status.active) == Status.active);
  assert(isenumToString!Level("HIGH"));
  assert(!isenumToString!Level("unknown"));
  Level result;
  assert(tryParseEnum!Level("high", result) && result == Level.high);
  assert(!tryParseEnum!Level("unknown", result));
}
