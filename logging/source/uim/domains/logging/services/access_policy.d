/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Role → scope mapping and scope checks.
module uim.domains.logging.services.access_policy;

import std.algorithm : canFind, map, sort, uniq;
import std.array : array;
import std.string : lastIndexOf;
import uim.domains.logging.enumerations;

@safe:

/// Prefix of the scopes in locally issued tokens ("logging.Read").
enum scopePrefix = "logging.";

struct AccessPolicy {
  /// Scopes granted by a set of roles.
  static Scope[] scopesFor(const UserRole[] roles) pure {
    Scope[] scopes;
    foreach (role; roles) {
      final switch (role) {
      case UserRole.viewer:
        scopes ~= Scope.read;
        break;
      case UserRole.ingestor:
        scopes ~= Scope.ingest;
        break;
      case UserRole.operator:
        scopes ~= [Scope.read, Scope.ingest, Scope.write];
        break;
      case UserRole.admin:
        scopes ~= [Scope.read, Scope.ingest, Scope.write, Scope.admin];
        break;
      }
    }
    return scopes.sort.uniq.array;
  }

  /// Scope names as carried in a token.
  static string[] scopeClaims(const UserRole[] roles) pure {
    return scopesFor(roles).map!(s => scopePrefix ~ cast(string) s).array;
  }

  /// Local name of a scope claim: "logging.Read" → "Read",
  /// XSUAA "uim-logging!t123.Read" → "Read".
  static string localName(string claim) pure {
    auto dot = claim.lastIndexOf('.');
    return dot >= 0 ? claim[dot + 1 .. $] : claim;
  }

  /// Do the token scopes grant `required`? Admin implies everything.
  static bool grants(const string[] claims, Scope required) pure {
    foreach (c; claims) {
      auto name = localName(c);
      if (name == cast(string) required || name == cast(string) Scope.admin)
        return true;
    }
    return false;
  }
}

///
unittest {
  assert(AccessPolicy.scopeClaims([UserRole.viewer]) == ["logging.Read"]);
  assert(AccessPolicy.scopesFor([UserRole.operator, UserRole.viewer]).length == 3);
  assert(AccessPolicy.grants(["logging.Read"], Scope.read));
  assert(!AccessPolicy.grants(["logging.Read"], Scope.write));
  assert(AccessPolicy.grants(["uim-logging!t1.Admin"], Scope.write));
  assert(AccessPolicy.grants(["uim-logging!t1.Ingest"], Scope.ingest));
}
