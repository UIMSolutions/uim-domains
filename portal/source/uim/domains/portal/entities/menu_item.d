/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.entities.menu_item;
// import uim.domains.portal.types;
import uim.domains.portal;
import uim.foundation.core.enumerations.conversion : enumText;
import std.algorithm : map;
import std.array : array;

mixin(ShowModule!());

@safe:
/// Navigation menu item within a site.
struct MenuItem {
  mixin EntityMixin!(MenuItemId);

  MenuItemId parentId; // empty = top-level
  string title;
  string icon;
  PageId targetPageId; // internal page link
  string targetUrl; // external URL
  NavigationTarget navigationTarget = NavigationTarget.inPlace;
  RoleId[] allowedRoleIds;
  int sortOrder;
  bool visible = true;
  
  Json toJson() const {
    auto j = entityToJson
      .set("parentId", idToText(parentId))
      .set("title", title)
      .set("icon", icon)
      .set("targetPageId", idToText(targetPageId))
      .set("targetUrl", targetUrl)
      .set("navigationTarget", enumText(navigationTarget))
      .set("allowedRoleIds", Json(allowedRoleIds.map!(r => Json(idToText(r))).array))
      .set("sortOrder", sortOrder)
      .set("visible", visible);

    return j;
  }
}
