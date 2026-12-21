/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// The audit fields every tenant scoped entity carries.
module uim.domains.events.entities.base;

import uim.domains.events;

mixin(ShowModule!());

@safe:

/// tenantId + id + created/updated by/at. An entity is "null" (not found)
/// while its id is not set.
mixin template TenantEntity(TId) {
  TenantId tenantId;
  TId id;
  UserId createdBy;
  SysTime createdAt;
  UserId updatedBy;
  SysTime updatedAt;

  bool isNull() const {
    return id.isNull;
  }
}
