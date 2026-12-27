// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.trust.entities.role_entity;

import uim.domains.trust;

mixin(ShowModule!());

@safe:
/// A role template that bundles one or more scopes into a named authorization unit.
/// Administrators assign roles to role collections; role collections are assigned to users.
struct RoleEntity {
  mixin EntityMixin!RoleId;
  string   name;             // unique role name, e.g. "Viewer"
  string   description;
  string[] scopeReferences;  // scope names or IDs included in this role
  string   appId;            // owning application
  
  Json toJson() const {
    auto srArr = Json.emptyArray;
    foreach (s; scopeReferences)
      srArr ~= Json(s);

    return entityToJson
      .set("name", name)
      .set("description", description)
      .set("appId", appId)
      .set("scopeReferences", srArr);
  }
}
