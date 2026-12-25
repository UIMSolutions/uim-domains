/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.ports.repositories.themes;
// import uim.domains.portal.entities.theme;
// import uim.domains.portal.types;
import uim.domains.portal;
import uim.domains.domain.entities.aggregate_repository : IAggregateRepository;
import uim.domains.domain : TenantId;

mixin(ShowModule!());

@safe:
/// Port: outgoing — theme persistence.
interface IThemeRepository : IAggregateRepository!(Theme, ThemeId, TenantId) {

  bool existsDefault(TenantId tenantId);
  Theme findDefault(TenantId tenantId);
  void removeDefault(TenantId tenantId);
  
}
