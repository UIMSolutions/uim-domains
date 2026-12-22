/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.documents.entities.favorite;

import uim.domains.documents.entities.base;
import uim.domains.documents.enumerations;
import uim.domains.documents.types;
import uim.foundation.core.datatypes.uuids.nulls : NULLID;

mixin(ShowModule!());

@safe:

/// Bookmark of a user.
struct Favorite {
  mixin TenantScoped!FavoriteId;

   UserId userId = UserId(NULLID);
  ResourceType resourceType;
  string resourceId;
}
