/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.ports.repositories.sections;

// import uim.domains.portal.entities.section;
// import uim.domains.portal.types;
import uim.domains.portal;
import uim.domains.domain.entities.aggregate_repository : IAggregateRepository;
import uim.domains.domain : TenantId;

mixin(ShowModule!());

@safe:
/// Port: outgoing — section persistence.
interface ISectionRepository : IAggregateRepository!(PortalSection, SectionId, TenantId) {

  size_t countByPage(TenantId tenantId, PageId pageId);
  PortalSection[] findByPage(TenantId tenantId, PageId pageId);
  void removeByPage(TenantId tenantId, PageId pageId);
  
}
