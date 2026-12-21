/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.trust.entities.user_assignment;

import uim.domains.trust;

mixin(ShowModule!());

@safe:
/// Assignment of a role collection to a specific user (or user group).
/// Mirrors the SAP BTP user-role-collection assignment.
struct UserAssignment {
  mixin EntityMixin!UserAssignmentId;

  UserId userId = UserId.init;           // subject identifier from IdP
  string userEmail;        // human-readable email
  RoleCollectionId roleCollectionId = RoleCollectionId.init; // assigned role collection
  string origin;           // IdP alias from which the user originates
  
  Json toJson() const {
    return entityToJson
      .set("userId", idToText(userId))
      .set("userEmail", userEmail)
      .set("roleCollectionId", idToText(roleCollectionId))
      .set("origin", origin);
  }
}
