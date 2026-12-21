/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// A role of the built-in login: a named set of scopes assigned to users.
/// The built-in roles (Viewer, Publisher, Operator,
/// Administrator) mirror the role templates of xs-security.json; they
/// cannot be deleted and the Administrator role always keeps all scopes.
module uim.domains.events.entities.role;

import uim.domains.events;
import uim.foundation.core.datatypes.identifiers.helper;

mixin(ShowModule!());

@safe:

struct Role {
  mixin TenantEntity!RoleId;

  string name;
  string description;
  string[] scopes;
  bool builtIn;

  bool grants(string scope_) const {
    return scopes.canFind(scope_);
  }

  void validate() const {
    requireId(id, "roleId");
    requireText(name, "name");
    requireMaxLength(name, 100, "name");
    requireMaxLength(description, 1000, "description");
    if (scopes.length == 0)
      throw EventMeshException.invalid("error.roleScopes");
    normalizeScopes(scopes);
  }
}

///
unittest {
  Role r;
  r.id = RoleId.fromValue("auditor");
  r.name = "Auditor";
  assert(failsWith(EventMeshErrorKind.invalid, () { r.validate(); }));
  r.scopes = ["Read", "Admin"];
  r.validate();
  assert(r.grants("Admin") && !r.grants("Release"));
}
