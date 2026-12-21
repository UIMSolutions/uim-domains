/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Business exceptions. An exception carries a message key and arguments of
/// the catalog (domain.exceptions.messages); `msg` is the English text, the
/// driving adapters render it in the language of the caller (localized) and
/// translate the kind into their protocol (HTTP status, OData error, CLI exit
/// code, GUI dialog).
module uim.domains.events.exceptions.errors;

import uim.domains.events;

mixin(ShowModule!());

@safe:

/// Category of a failure.
enum EventMeshErrorKind {
  invalid, /// malformed or incomplete input (400)
  notFound, /// a referenced resource does not exist (404)
  conflict, /// uniqueness conflict (409)
  ruleViolation, /// a business rule forbids the operation (422)
  unauthorized, /// missing or wrong credentials (401)
  forbidden /// the caller lacks the scope or does not own the resource (403)
}

class EventMeshException : Exception {
  EventMeshErrorKind kind;
  string key; /// message key of the catalog
  string[] args; /// arguments; "@<key>" arguments are catalog terms

  this(EventMeshErrorKind kind, string key, const string[] args, string file = __FILE__, size_t line = __LINE__) {
    super(renderMessage("en", key, args), file, line);
    this.kind = kind;
    this.key = key;
    this.args = args.dup;
  }

  /// The message in a language ("en", "de"; unknown languages fall back to English).
  string localized(string language) const {
    return renderMessage(language, key, args);
  }

  static EventMeshException invalid(string key, const string[] args...) {
    return new EventMeshException(EventMeshErrorKind.invalid, key, args);
  }

  /// "<Term> '<id>' not found" — term: catalog term key ("queue", "topic", …).
  static EventMeshException notFound(string term, string id) {
    return new EventMeshException(EventMeshErrorKind.notFound, "error.notFound", ["@term." ~ term, id]);
  }

  static EventMeshException conflict(string key, const string[] args...) {
    return new EventMeshException(EventMeshErrorKind.conflict, key, args);
  }

  /// "<Term> '<id>' already exists"
  static EventMeshException exists(string term, string id) {
    return new EventMeshException(EventMeshErrorKind.conflict, "error.exists", ["@term." ~ term, id]);
  }

  static EventMeshException ruleViolation(string key, const string[] args...) {
    return new EventMeshException(EventMeshErrorKind.ruleViolation, key, args);
  }

  static EventMeshException unauthorized(string key, const string[] args...) {
    return new EventMeshException(EventMeshErrorKind.unauthorized, key, args);
  }

  static EventMeshException forbidden(string key, const string[] args...) {
    return new EventMeshException(EventMeshErrorKind.forbidden, key, args);
  }
}


/// True if dg throws a EventMeshException of the kind (test helper).
bool failsWith(EventMeshErrorKind kind, scope void delegate() @safe dg) {
  try
    dg();
  catch (EventMeshException e)
    return e.kind == kind;
  return false;
}

/// Throw invalid if a required text is empty (field: term key, e.g. "name").
void requireText(string value, string field) {
  if (value.strip.length == 0)
    throw EventMeshException.invalid("error.required", "@field." ~ field);
}

/// Throw invalid if a text is longer than max characters.
void requireMaxLength(string value, size_t max, string field) {
  if (value.length > max)
    throw EventMeshException.invalid("error.tooLong", "@field." ~ field, max.to!string);
}

/// Throw invalid if a number is outside [min, max].
void requireRange(long value, long min, long max, string field) {
  if (value < min || value > max)
    throw EventMeshException.invalid("error.range", "@field." ~ field, min.to!string, max.to!string);
}

///
unittest {
  auto e = EventMeshException.notFound("queue", "beta");
  assert(e.msg == "Queue 'beta' not found", e.msg);
  assert(e.localized("de") == "Queue 'beta' wurde nicht gefunden", e.localized("de"));
  assert(failsWith(EventMeshErrorKind.notFound, () { throw EventMeshException.notFound("topic", "x"); }));
  assert(!failsWith(EventMeshErrorKind.conflict, () {}));
  assert(failsWith(EventMeshErrorKind.invalid, () { requireText(" ", "name"); }));
  assert(failsWith(EventMeshErrorKind.invalid, () { requireMaxLength("abc", 2, "name"); }));
  assert(failsWith(EventMeshErrorKind.invalid, () { requireRange(0, 1, 168, "maxQueues"); }));
}
