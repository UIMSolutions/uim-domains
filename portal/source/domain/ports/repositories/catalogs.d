/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.ports.repositories.catalogs;
// import uim.domains.portal.entities.catalog;
// import uim.domains.portal.types;
import uim.domains.portal;

mixin(ShowModule!());

@safe:
/// Port: outgoing — catalog persistence.
interface ICatalogRepository : IRepository!(Catalog, CatalogId) {

  size_t countByProvider(ProviderId providerId);
  Catalog[] findByProvider(ProviderId providerId);
  void removeByProvider(ProviderId providerId);
  
}
