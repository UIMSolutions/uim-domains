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
import uim.foundation.core.enums : tryEnumName, tryEnumWire;
import uim.domain;

mixin(ShowModule!());

@safe:

/// External value of an enum member.
string enumValue(E)(E value) if (is(E == enum)) {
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
// E parseEnum(E)(string text, E fallback) if (is(E == enum)) {
//   E result;
//   return tryParseEnum!E(text, result) ? result : fallback;
// }

/// Parse an enum by its protocol-facing text or symbolic member name.
/// Return an enum's protocol-facing text.
string enumText(E)(E value) if (is(E == enum)) {
  static foreach (memberName; __traits(allMembers, E)) {
    static if (memberName != "init") {
      if (value == mixin("E." ~ memberName)) {
        static if (is(E : string))
          return cast(string) value;
        else static if (memberName[$ - 1] == '_')
          return memberName[0 .. $ - 1];
        else
          return memberName;
      }
    }
  }
  return value.to!string;
}

E parseEnum(E)(string text, E fallback) if (is(E == enum)) {
  static foreach (memberName; __traits(allMembers, E)) {
    static if (memberName != "init") {
      if (icmp(text, memberName) == 0 || icmp(text, enumText(mixin("E." ~ memberName))) == 0)
        return mixin("E." ~ memberName);
    }
  }
  return fallback;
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

/// Characterize the legacy wire contract before migrating to Foundation.
unittest {
  enum Wire : string { ready = "R", stopped = "S" }
  enum Numeric { first = 1, version_ = 2 }
  assert(enumToString(Numeric.version_) == "version_");
  assert(enumToString(Wire.ready) == "R");
  assert(parseEnum!Wire("r", Wire.stopped) == Wire.ready);
  assert(parseEnum!Wire("ready", Wire.stopped) == Wire.stopped);
  assert(parseEnum!Wire(" R ", Wire.stopped) == Wire.stopped);
  assert(parseEnum!Numeric("version", Numeric.first) == Numeric.first);
  assert(parseEnum!Numeric("VERSION_", Numeric.first) == Numeric.version_);
  Wire result = Wire.stopped;
  assert(!tryParseEnum!Wire("unknown", result));
  assert(result == Wire.init);
}

/// Strict declared enum representation for new protocol integrations.
/// Unlike enumToString, rejects undeclared values. Existing wire APIs stay unchanged.
bool tryDeclaredEnumText(E)(E value, out string text) if (is(E == enum)) {
  alias T = Unqual!E;
  static if (is(Unqual!(OriginalType!T) == string))
    return tryEnumWire(cast(T) value, text);
  else
    return tryEnumName(cast(T) value, text);
}

@safe unittest {
  enum State : int { pending = 1, ready = 7, aliasReady = 7, version_ = 9 }
  enum Wire : string { ready = "R", stopped = "S" }
  string text;
  assert(tryDeclaredEnumText(State.aliasReady, text) && text == "ready");
  assert(tryDeclaredEnumText(State.version_, text) && text == "version_");
  assert(!tryDeclaredEnumText(cast(State) 2, text) && text is null);
  const Wire ready = Wire.ready;
  assert(tryDeclaredEnumText(ready, text) && text == "R");
  assert(!tryDeclaredEnumText(cast(Wire) "unknown", text) && text is null);
}
