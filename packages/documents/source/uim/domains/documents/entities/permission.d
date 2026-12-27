/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.documents.entities.permission;

import uim.domains.documents.entities.base;
import uim.domains.documents.enumerations;
import uim.domains.documents.types;

@safe:

/// Access control entry: `userName` gets `level` on a resource and — for
/// repositories and folders — on everything below it.
struct Permission {
  mixin TenantScoped!PermissionId;

  ResourceType resourceType;
  string resourceId;
  /// user name as in the token (`user_name` claim), compared case-insensitively
  string userName;
  PermissionLevel level = PermissionLevel.read;
}
