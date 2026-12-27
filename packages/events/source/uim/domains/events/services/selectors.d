/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Message selectors of subscriptions — a small, safe subset of the JMS
/// syntax: comparisons of message properties with = or <>, joined by AND:
///
///   priority = 'high' AND contentType <> 'text/plain'
module uim.domains.events.services.selectors;

import uim.domains.events;

mixin(ShowModule!());

@safe:

enum string[] selectorProperties = ["priority", "contentType", "correlationId", "deliveryMode", "replyTo", "topicString"];

struct SelectorTerm {
  string property;
  string value;
  bool negated;
}

/// The terms of a selector (none for ""); throws invalid on anything else.
SelectorTerm[] parseSelector(string selector) {
  SelectorTerm[] terms;
  auto rest = selector.strip;
  requireMaxLength(rest, 1000, "selector");
  EventMeshException bad() {
    return EventMeshException.invalid("error.invalidSelector", selector, selectorProperties.join(", "));
  }

  while (rest.length) {
    SelectorTerm t;
    foreach (p; selectorProperties)
      if (rest.length > p.length && rest[0 .. p.length].toLower == p.toLower)
        t.property = p;
    if (t.property.length == 0)
      throw bad();
    rest = rest[t.property.length .. $].stripLeft;
    if (rest.startsWith("<>")) {
      t.negated = true;
      rest = rest[2 .. $].stripLeft;
    } else if (rest.startsWith("="))
      rest = rest[1 .. $].stripLeft;
    else
      throw bad();
    if (!rest.startsWith("'"))
      throw bad();
    auto end = rest[1 .. $].indexOf('\'');
    if (end < 0)
      throw bad();
    t.value = rest[1 .. 1 + end];
    rest = rest[end + 2 .. $].stripLeft;
    terms ~= t;
    if (rest.length) {
      if (rest.length < 5 || rest[0 .. 3].toLower != "and" || rest[3] != ' ')
        throw bad();
      rest = rest[3 .. $].stripLeft;
    }
  }
  return terms;
}

/// Does the message satisfy the selector ("" = every message)?
bool selects(string selector, const EventMessage m) {
  string valueOf(string property) {
    switch (property) {
    case "priority":
      return cast(string) m.priority;
    case "contentType":
      return m.contentType;
    case "correlationId":
      return m.correlationId;
    case "deliveryMode":
      return cast(string) m.deliveryMode;
    case "replyTo":
      return m.replyTo;
    default:
      return m.topicString;
    }
  }

  return parseSelector(selector).all!(t => (valueOf(t.property) == t.value) != t.negated);
}

///
unittest {
  EventMessage m;
  m.priority = MessagePriority.high;
  assert(selects("", m) && selects("priority = 'high'", m) && !selects("priority='low'", m));
  assert(selects("priority = 'high' AND contentType <> 'text/plain'", m));
  assert(!selects("priority = 'high' and contentType = 'text/plain'", m));
  foreach (bad; ["price > 5", "priority = high", "priority = 'high' OR x = 'y'", "priority = 'a' AND", "priority = 'x"])
    assert(failsWith(EventMeshErrorKind.invalid, () { parseSelector(bad); }), bad);
}
