/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.entities.base;

import uim.domains.logging.types;
import uim.domains.domain.types.ids;
import uim.domains.domain.types.ids.user;
import uim.domains.domain.types.ids.tenant;

@safe:

/// Identity, tenant ownership and audit timestamps shared by all aggregates.
mixin template TenantScoped(IdT) {
  IdT id;
  TenantId tenantId;
  /// epoch millis
  long createdAt;
  long updatedAt;
  UserId createdBy;
}

/// Compile-time check that `T` is a tenant scoped aggregate.
enum isTenantScoped(T) = is(typeof(T.init.id.value) : string) && is(typeof(T.init.tenantId) == TenantId);
