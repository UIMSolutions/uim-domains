// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.portal.ports.repositories.tiles;
// import uim.domains.portal.entities.tile;
// import uim.domains.portal.types;
import uim.domains.portal;
import uim.domains.domain.entities.aggregate_repository : IAggregateRepository;
import uim.domains.domain : TenantId;

mixin(ShowModule!());

@safe:
/// Port: outgoing — tile / app launcher persistence.
interface ITileRepository : IAggregateRepository!(Tile, TileId, TenantId) {

  size_t countByCatalog(CatalogId catalogId);
  Tile[] findByCatalog(CatalogId catalogId, size_t offset = 0, size_t limit = 100);
  void removeByCatalog(CatalogId catalogId);
  
  Tile[] search(TenantId tenantId, string query, size_t offset = 0, size_t limit = 100);

}
