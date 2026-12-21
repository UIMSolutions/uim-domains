/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Value rules: resource names, endpoint addresses, e-mail addresses.
module uim.domains.events.types.names;

import uim.domains.events;

mixin(ShowModule!());

@safe:

/// Names of brokers, queues, topics, subscriptions, schemas, applications and bridges.
enum size_t maxNameLength = 200;
enum size_t maxDescriptionLength = 1000;

/// A required, printable name of up to maxNameLength characters.
void requireName(string name) {
  requireText(name, "name");
  requireMaxLength(name, maxNameLength, "name");
  if (name.any!(c => c < ' '))
    throw EventMeshException.invalid("error.controlCharacters", "@field.name");
}

/// "scheme://host…" with one of the schemes, "" is accepted (optional addresses).
void requireAddress(string uri, const string[] schemes, string field) {
  auto u = uri.strip;
  if (u.length == 0)
    return;
  requireMaxLength(u, 500, field);
  auto i = u.indexOf("://");
  auto ok = i > 0 && schemes.canFind(u[0 .. i].toLower) && u.length > i + 3 && !u.any!(c => c <= ' ');
  if (!ok)
    throw EventMeshException.invalid("error.invalidAddress", "@field." ~ field, uri, schemes.join(", "));
}

/// Case insensitive equality of names.
bool sameName(string a, string b) {
  import std.uni : icmp;

  return icmp(a, b) == 0;
}

/// "" or a plausible e-mail address (one @, a dot in the domain, no spaces).
bool isValidEmail(string email) pure {
  auto e = email.strip;
  auto at = e.indexOf('@');
  return at > 0 && at == e.lastIndexOf('@') && e[at + 1 .. $].canFind('.') && !e.canFind(' ') && e[$ - 1] != '.'
    && e.length <= 254;
}

void requireEmail(string email, string field = "email") {
  if (email.strip.length && !isValidEmail(email))
    throw EventMeshException.invalid("error.invalidEmail", email);
}

///
unittest {
  requireName("orders/created");
  assert(failsWith(EventMeshErrorKind.invalid, () { requireName(" "); }));
  assert(failsWith(EventMeshErrorKind.invalid, () { requireName("a\nb"); }));
  requireAddress("tcps://broker.example.com:55443", ["tcp", "tcps"], "smfUri");
  requireAddress("", ["tcp"], "smfUri");
  assert(failsWith(EventMeshErrorKind.invalid, () { requireAddress("file:///etc/passwd", ["https"], "webhookUrl"); }));
  assert(failsWith(EventMeshErrorKind.invalid, () { requireAddress("https://", ["https"], "webhookUrl"); }));
  assert(sameName("Orders", "ORDERS") && isValidEmail("ops@example.com") && !isValidEmail("ops@example"));
}
