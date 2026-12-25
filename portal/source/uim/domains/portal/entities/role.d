/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.entities.role;
// import uim.domains.portal.types;
import uim.domains.portal;
import uim.foundation.core.enumerations.conversion : enumText;
import std.algorithm : map;
import std.array : array;

mixin(ShowModule!());

@safe:
/// Role for portal access — controls what content users can see.
struct Role {
  mixin EntityMixin!RoleId;

  string name;
  string description;
  RoleScope scope_ = RoleScope.site;
  string[] userIds;
  string[] groupIds;
  
  Json toJson() const {
    return entityToJson
      .set("name", name)
      .set("description", description)
      .set("scope", enumText(scope_))
      .set("userIds", Json(userIds.map!(v => Json(v)).array))
      .set("groupIds", Json(groupIds.map!(v => Json(v)).array));
  }
}

unittest {
  mixin
  Role role;
  role.initEntity();
  role.scope_ = RoleScope.catalog;
  role.userIds = ["ada"];
  auto json = role.toJson();
  assert(json["scope"] == Json("catalog"));
  assert(json["userIds"][0] == Json("ada"));
  assert(json["groupIds"].isArray && json["groupIds"].length == 0);
}
