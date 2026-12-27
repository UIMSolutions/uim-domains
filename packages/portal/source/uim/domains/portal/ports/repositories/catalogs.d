// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.portal.ports.repositories.catalogs;
// import uim.domains.portal.entities.catalog;
// import uim.domains.portal.types;
import uim.domains.portal;
import uim.domains.domain.entities.aggregate_repository : IAggregateRepository;
import uim.domains.domain : TenantId;

mixin(ShowModule!());

@safe:
/// Port: outgoing — catalog persistence.
interface ICatalogRepository : IAggregateRepository!(Catalog, CatalogId, TenantId) {

  size_t countByProvider(ProviderId providerId);
  Catalog[] findByProvider(ProviderId providerId);
  void removeByProvider(ProviderId providerId);
  
}
