/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.ports.repositories.roles;
// import uim.domains.portal.entities.role;
// import uim.domains.portal.types;

import uim.domains.portal;
import uim.domains.domain.entities.aggregate_repository : IAggregateRepository;
import uim.domains.domain : TenantId;

mixin(ShowModule!());

@safe:
/// Port: outgoing — role persistence.
interface IRoleRepository : IAggregateRepository!(Role, RoleId, TenantId) {

  bool existsByName(TenantId tenantId, string name);
  Role findByName(TenantId tenantId, string name);
  void removeByName(TenantId tenantId, string name);

  size_t countByUser(UserId userId);
  Role[] findByUser(UserId userId);
  void removeByUser(UserId userId);

}
