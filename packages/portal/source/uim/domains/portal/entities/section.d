// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.portal.entities.section;
// import uim.domains.portal.types;

import uim.domains.portal;
import std.algorithm : map;
import std.array : array;

mixin(ShowModule!());

@safe:
/// A section within a page — groups tiles together.
struct PortalSection {
  mixin EntityMixin!(SectionId);

  PageId pageId;
  string title;
  TileId[] tileIds;
  int sortOrder;
  bool visible = true;
  int columns = 4; // grid columns
  
  Json toJson() const {
    return entityToJson()
      .set("pageId", idToText(pageId))
      .set("title", title)
      .set("tileIds", Json(tileIds.map!(t => Json(idToText(t))).array))
      .set("sortOrder", sortOrder)
      .set("visible", visible)
      .set("columns", columns);
  }
}
