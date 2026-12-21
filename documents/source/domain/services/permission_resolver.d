/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Effective permission of a user on a resource.
///
/// effective = max(baseline from token scopes,
///                 ownership (creator of the resource or of an ancestor),
///                 explicit grants on the resource and all its ancestors,
///                 active internal shares of the document)
///
/// Grants inherit downwards: repository → folders → sub folders → documents.
module uim.domains.documents.services.permission_resolver;

import uim.domains.documents.enumerations;

@safe:

/// One node of the containment chain, from the resource itself up to the repository.
struct AccessNode {
  ResourceType type;
  string id;
  /// the caller created this node
  bool ownedByCaller;
}

/// Looks up the explicit grant of the caller on one node.
alias GrantLookup = PermissionLevel delegate(ResourceType type, string id) @safe;

PermissionLevel resolvePermission(PermissionLevel baseline, const AccessNode[] chain, scope GrantLookup grantOf) {
  auto level = baseline;
  foreach (node; chain) {
    if (level == PermissionLevel.owner)
      break;
    if (node.ownedByCaller)
      level = PermissionLevel.owner;
    else
      level = maxLevel(level, grantOf(node.type, node.id));
  }
  return level;
}

///
unittest {
  PermissionLevel[string] grants = ["folder:f1": PermissionLevel.write];
  auto lookup = (ResourceType t, string id) @safe {
    auto k = cast(string) t ~ ":" ~ id;
    return k in grants ? grants[k] : PermissionLevel.none;
  };
  auto chain = [AccessNode(ResourceType.document, "d1"), AccessNode(ResourceType.folder, "f2"),
    AccessNode(ResourceType.folder, "f1"), AccessNode(ResourceType.repository, "r1")];
  // grant on an ancestor folder is inherited
  assert(resolvePermission(PermissionLevel.read, chain, lookup) == PermissionLevel.write);
  // no grant → baseline
  assert(resolvePermission(PermissionLevel.none, chain[0 .. 2], lookup) == PermissionLevel.none);
  // creator owns
  auto owned = [AccessNode(ResourceType.document, "d1", true)];
  assert(resolvePermission(PermissionLevel.read, owned, lookup) == PermissionLevel.owner);
}
