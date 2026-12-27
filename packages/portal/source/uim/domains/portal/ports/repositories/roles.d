// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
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
