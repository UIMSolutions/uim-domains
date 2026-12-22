/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.entities.page;
// import uim.domains.portal.types;
import uim.domains.portal;
import uim.foundation.core.enumerations.conversion : enumText;
import std.algorithm : map;
import std.array : array;

mixin(ShowModule!());

@safe:
/// A page within a site; contains sections.
struct Page {
  mixin EntityMixin!(PageId);

  SiteId siteId = SiteId.init;
  string title;
  string description;
  string alias_; // URL-friendly path
  PageLayout layout = PageLayout.freeform;
  SectionId[] sectionIds;
  RoleId[] allowedRoleIds;
  int sortOrder;
  bool visible = true;

  Json toJson() const {
      return entityToJson
          .set("siteId", idToText(siteId))
          .set("title", title)
          .set("description", description)
          .set("alias", alias_)
          .set("layout", enumText(layout))
          .set("sectionIds", Json(sectionIds.map!(id => Json(idToText(id))).array))
          .set("allowedRoleIds", Json(allowedRoleIds.map!(id => Json(idToText(id))).array))
          .set("sortOrder", sortOrder)
          .set("visible", visible);
  }
}

unittest {
  Page page;
  page.initEntity();
  page.sectionIds = [SectionId("0001")];
  auto json = page.toJson();
  assert(json["sectionIds"][0] == Json("0001"));
  assert(json["allowedRoleIds"].isArray && json["allowedRoleIds"].length == 0);
  assert(json["layout"] == Json("freeform"));
}
