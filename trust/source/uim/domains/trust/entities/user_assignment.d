// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.trust.entities.user_assignment;

import uim.domains.trust;

mixin(ShowModule!());

@safe:
/// Assignment of a role collection to a specific user (or user group).
/// Mirrors the SAP BTP user-role-collection assignment.
struct UserAssignment {
  mixin EntityMixin!UserAssignmentId;

  UserId userId = UserId(NULLID);           // subject identifier from IdP
  string userEmail;        // human-readable email
  RoleCollectionId roleCollectionId = RoleCollectionId(NULLID); // assigned role collection
  string origin;           // IdP alias from which the user originates
  
  Json toJson() const {
    return entityToJson
      .set("userId", userId)
      .set("userEmail", userEmail)
      .set("roleCollectionId", roleCollectionId)
      .set("origin", origin);
  }
}
