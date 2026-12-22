/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Authorization scopes (XSUAA local scope names; the built-in login maps
/// roles to the same names) and the caller of a use case.
///
///   Read     read the mesh (brokers, queues, topics, subscriptions,
///            messages, schemas, applications, bridges) and the KPIs
///   Publish  publish, receive, acknowledge and reject messages; implies Read
///   Manage   create, change and delete the resources of the mesh, purge
///            queues, demo content and housekeeping; implies Publish
///   Admin    administration: users, roles, the audit log and — in the
///            provider tenant — the tenant registry
module uim.domains.events.types.scopes;

import uim.domains.events;

mixin(ShowModule!());

@safe:

enum string readScope = "Read";
enum string publishScope = "Publish";
enum string manageScope = "Manage";
enum string adminScope = "Admin";

immutable string[] knownScopes = [readScope, publishScope, manageScope, adminScope];

/// The canonical name of a scope ("" if unknown; case insensitive).
string canonicalScope(string name) {
  import std.uni : icmp;

  auto t = name.strip;
  foreach (k; knownScopes)
    if (icmp(k, t) == 0)
      return k;
  return "";
}

/// Validated, de-duplicated scopes in canonical order. Every scope implies
/// Read; Manage implies Publish.
string[] normalizeScopes(const string[] scopes) {
  bool[string] wanted;
  foreach (s; scopes) {
    if (s.strip.length == 0)
      continue;
    auto canonical = canonicalScope(s);
    if (canonical.length == 0)
      throw EventMeshException.invalid("error.unknownScope", s.strip, knownScopes.join(", "));
    wanted[canonical] = true;
  }
  if (wanted.length)
    wanted[readScope] = true;
  if (manageScope in wanted)
    wanted[publishScope] = true;
  string[] result;
  foreach (k; knownScopes)
    if (k in wanted)
      result ~= k;
  return result;
}

/// The scopes after granting one (normalized: the implied ones are added).
string[] grantScope(const string[] scopes, string scope_) {
  return normalizeScopes(scopes ~ scope_);
}

/// The scopes after revoking one. The scopes that imply it go too
/// (Manage ⊃ Publish ⊃ Read; every scope implies Read), else normalizing
/// would grant it again.
string[] revokeScope(const string[] scopes, string scope_) {
  auto s = canonicalScope(scope_);
  if (s.length == 0)
    throw EventMeshException.invalid("error.unknownScope", scope_, knownScopes.join(", "));
  string[] drop = [s];
  if (s == readScope)
    drop = knownScopes.dup;
  else if (s == publishScope)
    drop ~= manageScope;
  return normalizeScopes(normalizeScopes(scopes).filter!(x => !drop.canFind(x)).array);
}

/// Who calls a use case. `trusted` callers (CLI, the worker, an HTTP server
/// without authentication) pass every scope check; otherwise the scopes
/// come from the verified token.
struct Caller {
  UserId user;
  string[] scopes;
  bool trusted;

  /// A trusted local caller (CLI, worker, tests).
  static Caller system(string user = "system") {
    Caller c;
    c.user = UserId(user);
    c.trusted = true;
    return c;
  }

  /// A caller with the given scopes (token of the built-in login or XSUAA).
  static Caller withScopes(string user, const string[] scopes) {
    Caller c;
    c.user = UserId(user);
    c.scopes = scopes.dup;
    return c;
  }

  /// Scopes are matched exactly or by their local part ("app!t1.Manage" → Manage).
  bool has(string scope_) const {
    if (trusted)
      return true;
    foreach (s; scopes) {
      if (s == scope_)
        return true;
      auto dot = s.lastIndexOf('.');
      if (dot >= 0 && s[dot + 1 .. $] == scope_)
        return true;
    }
    return false;
  }

  void require(string scope_) const {
    if (!has(scope_))
      throw EventMeshException.forbidden("error.missingScope", scope_);
  }
}

///
unittest {
  assert(normalizeScopes(["manage", " admin "]) == ["Read", "Publish", "Manage", "Admin"]);
  assert(normalizeScopes(["publish"]) == ["Read", "Publish"]);
  assert(normalizeScopes([]).length == 0 && normalizeScopes(knownScopes) == knownScopes);
  assert(failsWith(EventMeshErrorKind.invalid, () { normalizeScopes(["root"]); }));
  auto c = Caller.withScopes("ada", ["xsapp!t1.Publish", "Read"]);
  assert(c.has("Publish") && !c.has("Manage"));
  assert(failsWith(EventMeshErrorKind.forbidden, () { c.require(manageScope); }));
  assert(Caller.system.has(adminScope));
  assert(grantScope(["Read"], "Manage") == ["Read", "Publish", "Manage"]);
  assert(revokeScope(["Read", "Publish", "Manage", "Admin"], "Publish") == ["Read", "Admin"]);
  assert(revokeScope(["Read", "Admin"], "Read").length == 0);
}
