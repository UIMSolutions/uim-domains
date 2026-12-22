/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.entities.tile;
// import uim.domains.portal.types;
import uim.domains.portal;
import uim.foundation.core.enumerations.conversion : enumText;
import std.algorithm : map;
import std.array : array;

mixin(ShowModule!());

@safe:
/// A tile / app launcher within a section.
struct Tile {
  mixin EntityMixin!(TileId);

  CatalogId catalogId;
  string title;
  string subtitle;
  string description;
  string icon; // icon identifier (e.g., "sap-icon://home")
  string info; // dynamic info text
  TileType tileType = TileType.static_;
  AppType appType = AppType.url;
  string url; // launch URL
  string appId; // application component ID
  NavigationTarget navigationTarget = NavigationTarget.inPlace;
  string[] keywords;
  RoleId[] allowedRoleIds;
  TileConfiguration config;
  int sortOrder;
  bool visible = true;
  
  Json toJson() const {
    auto j = entityToJson
      .set("catalogId", idToText(catalogId))
      .set("title", title)
      .set("subtitle", subtitle)
      .set("description", description)
      .set("icon", icon)
      .set("info", info)
      .set("tileType", enumText(tileType))
      .set("appType", enumText(appType))
      .set("url", url)
      .set("appId", appId)
      .set("navigationTarget", enumText(navigationTarget))
      .set("keywords", Json(keywords.map!(v => Json(v)).array))
      .set("allowedRoleIds", Json(allowedRoleIds.map!(r => Json(idToText(r))).array))
      .set("config", config.toJson())
      .set("sortOrder", sortOrder)
      .set("visible", visible);

    return j;
  }
}
/// Additional tile configuration.
struct TileConfiguration {
  string serviceUrl; // OData service URL for dynamic tiles
  string serviceRefreshInterval; // refresh interval in seconds
  string numberUnit; // KPI unit
  string targetNumber; // KPI target
  string indicatorColor; // "Positive", "Critical", "Negative", "Neutral"
  string sizeBehavior; // "Responsive", "Small"

  Json toJson() const {
    return Json.emptyObject
      .set("serviceUrl", serviceUrl)
      .set("serviceRefreshInterval", serviceRefreshInterval)
      .set("numberUnit", numberUnit)
      .set("targetNumber", targetNumber)
      .set("indicatorColor", indicatorColor)
      .set("sizeBehavior", sizeBehavior);
  }
}

unittest {
  Tile tile;
  tile.initEntity();
  tile.keywords = ["erp"];
  tile.allowedRoleIds = [RoleId("0007")];
  tile.config.serviceUrl = "/odata";
  auto json = tile.toJson();
  assert(json["tileType"] == Json("static"));
  assert(json["allowedRoleIds"][0] == Json("0007"));
  assert(json["keywords"][0] == Json("erp"));
  assert(json["config"]["serviceUrl"] == Json("/odata"));
}

