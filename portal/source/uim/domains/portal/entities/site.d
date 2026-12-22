/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.entities.site;
// import uim.domains.portal.types;
import uim.domains.portal;
import uim.foundation.core.enumerations.conversion : enumText;
import std.algorithm : map;
import std.array : array;

mixin(ShowModule!());

@safe:
/// Portal site — the top-level container for pages, navigation, and content.
struct Site {
  mixin EntityMixin!(SiteId);

  string name;
  string description;
  string alias_; // URL-friendly slug
  SiteStatus status = SiteStatus.draft;
  ThemeId themeId;
  string[] pageIds;
  MenuItemId[] menuItemIds;
  RoleId[] allowedRoleIds;
  SiteSettings settings;

  bool isPublished() const {
    return status == SiteStatus.published;
  }

  Json toJson() const {
    auto j = entityToJson
      .set("name", name)
      .set("description", description)
      .set("alias", alias_)
      .set("status", enumText(status))
      .set("themeId", idToText(themeId))
      .set("pageIds", Json(pageIds.map!(v => Json(v)).array))
      .set("menuItemIds", Json(menuItemIds.map!(id => Json(idToText(id))).array))
      .set("allowedRoleIds", Json(allowedRoleIds.map!(id => Json(idToText(id))).array))
      .set("settings", settings.toJson());

    return j;
  }
}
/// Site-level settings.
struct SiteSettings {
  string logoUrl;
  string faviconUrl;
  string footerText;
  string copyrightText;
  string defaultLanguage;
  string[] supportedLanguages;
  bool showPersonalization;
  bool showNotifications;
  bool showSearch;
  bool showUserActions;

  Json toJson() const {
    return Json.emptyObject
      .set("logoUrl", logoUrl)
      .set("faviconUrl", faviconUrl)
      .set("footerText", footerText)
      .set("copyrightText", copyrightText)
      .set("defaultLanguage", defaultLanguage)
      .set("supportedLanguages", Json(supportedLanguages.map!(v => Json(v)).array))
      .set("showPersonalization", showPersonalization)
      .set("showNotifications", showNotifications)
      .set("showSearch", showSearch)
      .set("showUserActions", showUserActions);
  }
}

unittest {
  Site site;
  site.initEntity();
  site.pageIds = ["000123"];
  site.menuItemIds = [MenuItemId("navigation")];
  site.settings.supportedLanguages = ["de", "en"];
  auto json = site.toJson();
  assert(json["pageIds"][0] == Json("000123"));
  assert(json["menuItemIds"][0] == Json("navigation"));
  assert(json["settings"]["supportedLanguages"][1] == Json("en"));
  assert(json["themeId"] == Json(""));
}

