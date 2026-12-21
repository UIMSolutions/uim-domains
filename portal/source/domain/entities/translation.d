/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.entities.translation;
// import uim.domains.portal.types;
import uim.domains.portal;

mixin(ShowModule!());

@safe:
/// Translation entry for portal content (i18n).
struct Translation {
  mixin TenantEntity!TranslationId;

  string resourceType; // "site", "page", "tile", "section", "menuItem"
  string resourceId; // ID of the resource
  string fieldName; // "title", "description", etc.
  string language; // ISO 639-1 code (e.g., "de", "fr")
  string value; // translated text

  Json toJson() const {
    auto j = entityToJson
      .set("resourceType", resourceType)
      .set("resourceId", resourceId)
      .set("fieldName", fieldName)
      .set("language", language)
      .set("value", value);

    return j;
  }
}
