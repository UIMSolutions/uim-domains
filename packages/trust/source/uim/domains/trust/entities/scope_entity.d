// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.trust.entities.scope_entity;

import uim.domains.trust;
import uim.domains.trust.types.ids.scope_;

mixin(ShowModule!());

@safe:
/// A fine-grained authorization scope.
/// Scopes are referenced by roles and requested by OAuth 2.0 clients.
struct ScopeEntity {
  mixin EntityMixin!ScopeId;
  string  name;         // unique scope name, e.g. "app.Read"
  string  description;
  string  appId;        // owning application
  
  Json toJson() const {
    return entityToJson
      .set("name", name)
      .set("description", description)
      .set("appId", appId);
  }
}
