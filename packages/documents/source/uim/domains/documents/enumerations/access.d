/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Access control enumerations.
module uim.domains.documents.enumerations.access;

@safe:

/// Access levels on a repository, folder or document (ordered).
enum PermissionLevel : string {
  none = "none",
  /// browse, read metadata, download content
  read = "read",
  /// + create, upload versions, check out / in, edit metadata, move
  write = "write",
  /// + delete, share, grant permissions (up to admin)
  admin = "admin",
  /// + grant owner
  owner = "owner",
}

/// Numeric rank of a level (none = 0 … owner = 4).
int rank(PermissionLevel level) pure nothrow @nogc {
  final switch (level) {
  case PermissionLevel.none: return 0;
  case PermissionLevel.read: return 1;
  case PermissionLevel.write: return 2;
  case PermissionLevel.admin: return 3;
  case PermissionLevel.owner: return 4;
  }
}

/// The higher of two levels.
PermissionLevel maxLevel(PermissionLevel a, PermissionLevel b) pure nothrow @nogc {
  return rank(a) >= rank(b) ? a : b;
}

/// True if `actual` is at least `required`.
bool satisfies(PermissionLevel actual, PermissionLevel required) pure nothrow @nogc {
  return rank(actual) >= rank(required);
}

enum ResourceType : string {
  repository = "repository",
  folder = "folder",
  document = "document",
}

enum ShareType : string {
  /// a user of the same tenant (acts as a permission grant)
  internal = "internal",
  /// link for a named external recipient (token, read only, expiring)
  external = "external",
  /// anonymous link (token, read only, expiring)
  public_ = "public",
}

enum ShareStatus : string {
  active = "active",
  expired = "expired",
  revoked = "revoked",
}

///
unittest {
  assert(maxLevel(PermissionLevel.read, PermissionLevel.admin) == PermissionLevel.admin);
  assert(satisfies(PermissionLevel.owner, PermissionLevel.write));
  assert(!satisfies(PermissionLevel.none, PermissionLevel.read));
}
