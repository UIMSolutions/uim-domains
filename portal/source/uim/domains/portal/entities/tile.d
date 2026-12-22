/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.entities.tile;
// import uim.domains.portal.types;
import uim.domains.portal;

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
      .set("tileType", tileType.toString())
      .set("appType", appType.toString())
      .set("url", url)
      .set("appId", appId)
      .set("navigationTarget", navigationTarget.toString())
      .set("keywords", keywords)
      .set("allowedRoleIds", allowedRoleIds.map!(r => r.value))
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
}
