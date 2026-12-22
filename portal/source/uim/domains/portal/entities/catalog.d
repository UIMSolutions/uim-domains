/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.entities.catalog;
// import uim.domains.portal.types;
import uim.domains.portal;
import std.algorithm : map;
import std.array : array;

mixin(ShowModule!());

@safe:
/// Content catalog — groups tiles for content administration.
struct Catalog {
  mixin EntityMixin!(CatalogId);

  string title;
  string description;
  ProviderId providerId;
  TileId[] tileIds;
  RoleId[] allowedRoleIds;
  bool active = true;

  Json toJson() const {
    auto j = entityToJson
      .set("title", title)
      .set("description", description)
      .set("providerId", idToText(providerId))
      .set("tileIds", Json(tileIds.map!(id => Json(idToText(id))).array))
      .set("allowedRoleIds", Json(allowedRoleIds.map!(id => Json(idToText(id))).array))
      .set("active", active);

    return j;
  }
}
