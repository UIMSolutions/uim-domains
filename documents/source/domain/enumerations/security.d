/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.documents.enumerations.security;

@safe:

/// Business roles of a document management user.
enum UserRole : string {
  /// browse and download everything in the tenant
  viewer = "viewer",
  /// viewer + create repositories content, upload, check out / in, edit
  editor = "editor",
  /// everything incl. repositories, permissions, shares and users
  admin = "admin",
}

/// Authorization scopes carried in the JWT `scope` claim ("documents.<Scope>").
enum Scope : string {
  read = "Read",
  write = "Write",
  admin = "Admin",
}
