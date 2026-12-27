// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.portal.entities.translation;
// import uim.domains.portal.types;
import uim.domains.portal;

mixin(ShowModule!());

@safe:
/// Translation entry for portal content (i18n).
struct Translation {
  mixin EntityMixin!TranslationId;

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
