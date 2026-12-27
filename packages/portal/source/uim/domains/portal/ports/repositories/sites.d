// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.portal.ports.repositories.sites;
// import uim.domains.portal.entities.site;
// import uim.domains.portal.types;
import uim.domains.portal;
import uim.domains.domain.entities.aggregate_repository : IAggregateRepository;
import uim.domains.domain : TenantId;

mixin(ShowModule!());

@safe:
/// Port: outgoing — site persistence.
interface ISiteRepository : IAggregateRepository!(Site, SiteId, TenantId) {

  bool existsByAlias(TenantId tenantId, string alias_);
  Site findByAlias(TenantId tenantId, string alias_);
  void removeByAlias(TenantId tenantId, string alias_);

  size_t countByStatus(TenantId tenantId, SiteStatus status);
  Site[] findByStatus(TenantId tenantId, SiteStatus status, size_t offset = 0, size_t limit = 100);
  void removeByStatus(TenantId tenantId, SiteStatus status);
  
}
