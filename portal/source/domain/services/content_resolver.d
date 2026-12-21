/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.services.content_resolver;
// import uim.domains.portal.entities.site;
// import uim.domains.portal.entities.page;
// import uim.domains.portal.entities.section;
// import uim.domains.portal.entities.tile;
// import uim.domains.portal.entities.menu_item;
// import uim.domains.portal.types;
import uim.domains.portal;

mixin(ShowModule!());

@safe:
/// Resolved site tree — a fully expanded view of a site for rendering.
struct ResolvedSite {
  Site site;
  ResolvedPage[] pages;
  MenuItem[] menuItems;
}

struct ResolvedPage {
  Page page;
  ResolvedSection[] sections;
}

struct ResolvedSection {
  PortalSection section;
  Tile[] tiles;
}
