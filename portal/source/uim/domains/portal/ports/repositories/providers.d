/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.ports.repositories.providers;
// import uim.domains.portal.entities.content_provider;
// import uim.domains.portal.types;
import uim.domains.portal;
import uim.domains.domain.entities.aggregate_repository : IAggregateRepository;
import uim.domains.domain : TenantId;

mixin(ShowModule!());

@safe:
/// Port: outgoing — content provider persistence.
interface IProviderRepository : IAggregateRepository!(ContentProvider, ProviderId, TenantId) {

  bool existsByName(string name);
  ContentProvider findByName(string name);
  void removeByName(string name);

  size_t countByType(TenantId tenantId, ProviderType type);
  ContentProvider[] findByType(TenantId tenantId, ProviderType type);
  void removeByType(TenantId tenantId, ProviderType type);

}
