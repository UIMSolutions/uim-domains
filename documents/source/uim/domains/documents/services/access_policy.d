/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Role → scope mapping, scope checks and scope → baseline permission level.
module uim.domains.documents.services.access_policy;

import std.algorithm : map, sort, uniq;
import std.array : array;
import std.string : lastIndexOf;
import uim.domains.documents.enumerations;

@safe:

/// Prefix of the scopes in locally issued tokens ("documents.Read").
enum scopePrefix = "documents.";

struct AccessPolicy {
  /// Scopes granted by a set of roles.
  static Scope[] scopesFor(const UserRole[] roles) pure {
    Scope[] scopes;
    foreach (role; roles) {
      final switch (role) {
      case UserRole.viewer:
        scopes ~= Scope.read;
        break;
      case UserRole.editor:
        scopes ~= [Scope.read, Scope.write];
        break;
      case UserRole.admin:
        scopes ~= [Scope.read, Scope.write, Scope.admin];
        break;
      }
    }
    return scopes.sort.uniq.array;
  }

  /// Scope names as carried in a token.
  static string[] scopeClaims(const UserRole[] roles) pure {
    return scopesFor(roles).map!(s => scopePrefix ~ cast(string) s).array;
  }

  /// Local name of a scope claim: "documents.Read" → "Read",
  /// XSUAA "neko-documents!t123.Read" → "Read".
  static string localName(string claim) pure {
    auto dot = claim.lastIndexOf('.');
    return dot >= 0 ? claim[dot + 1 .. $] : claim;
  }

  /// Do the token scopes grant `required`? Admin implies everything, Write implies Read.
  static bool grants(const string[] claims, Scope required) pure {
    foreach (c; claims) {
      auto name = localName(c);
      if (name == cast(string) required || name == cast(string) Scope.admin)
        return true;
      if (required == Scope.read && name == cast(string) Scope.write)
        return true;
    }
    return false;
  }

  /// Tenant-wide permission level implied by the scopes. Explicit grants on a
  /// resource can only raise it (see PermissionResolver).
  static PermissionLevel baseline(const string[] claims) pure {
    if (grants(claims, Scope.admin))
      return PermissionLevel.owner;
    if (grants(claims, Scope.write))
      return PermissionLevel.write;
    if (grants(claims, Scope.read))
      return PermissionLevel.read;
    return PermissionLevel.none;
  }
}

///
unittest {
  assert(AccessPolicy.scopeClaims([UserRole.viewer]) == ["documents.Read"]);
  assert(AccessPolicy.scopesFor([UserRole.editor, UserRole.viewer]).length == 2);
  assert(AccessPolicy.grants(["documents.Read"], Scope.read));
  assert(!AccessPolicy.grants(["documents.Read"], Scope.write));
  assert(AccessPolicy.grants(["documents.Write"], Scope.read));
  assert(AccessPolicy.grants(["neko-documents!t1.Admin"], Scope.write));
  assert(AccessPolicy.baseline(["documents.Write"]) == PermissionLevel.write);
  assert(AccessPolicy.baseline(["documents.Admin"]) == PermissionLevel.owner);
  assert(AccessPolicy.baseline(["other.Scope"]) == PermissionLevel.none);
}
