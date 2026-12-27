/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.enumerations.level;

import uim.domains.logging.enumerations.helpers;

@safe:

/// Log severity, ordered from least to most severe.
enum LogLevel : string {
  trace = "trace",
  debug_ = "debug",
  info = "info",
  warning = "warning",
  error = "error",
  fatal = "fatal",
}

/// Numeric rank for severity comparisons (trace = 0 … fatal = 5).
int rank(LogLevel level) pure nothrow @nogc {
  final switch (level) {
  case LogLevel.trace: return 0;
  case LogLevel.debug_: return 1;
  case LogLevel.info: return 2;
  case LogLevel.warning: return 3;
  case LogLevel.error: return 4;
  case LogLevel.fatal: return 5;
  }
}

/// Parse a level including common aliases (warn, err, critical, …).
LogLevel toLogLevel(string raw, LogLevel fallback = LogLevel.info) pure {
  import std.uni : toLower;

  switch (raw.toLower) {
  case "warn": return LogLevel.warning;
  case "err": return LogLevel.error;
  case "critical", "crit", "panic", "emergency": return LogLevel.fatal;
  case "dbg", "verbose": return LogLevel.debug_;
  case "information", "notice": return LogLevel.info;
  default: return parseMember!LogLevel(raw, fallback);
  }
}

///
unittest {
  assert("WARN".toLogLevel == LogLevel.warning);
  assert("debug".toLogLevel == LogLevel.debug_);
  assert("bogus".toLogLevel == LogLevel.info);
  assert(rank(LogLevel.error) > rank(LogLevel.warning));
}
