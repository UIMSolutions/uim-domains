// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.portal.entities.content_provider;
// mport uim.domains.portal.types;
import uim.domains.portal;
import uim.foundation.core.enumerations.conversion : enumText;
import std.algorithm : map;
import std.array : array;

mixin(ShowModule!());

@safe:
/// Content provider — source of apps and content.
struct ContentProvider {
  mixin EntityMixin!(ProviderId);

  string name;
  string description;
  ProviderType providerType = ProviderType.local;
  string contentEndpointUrl; // URL for federated/remote content
  string authToken; // bearer token for remote providers
  bool active = true;
  CatalogId[] catalogIds;
  long lastSyncedAt;

  Json toJson() const {
    auto j = entityToJson
      .set("name", name)
      .set("description", description)
      .set("providerType", enumText(providerType))
      .set("contentEndpointUrl", contentEndpointUrl)
      .set("active", active)
      .set("catalogIds", Json(catalogIds.map!(id => Json(idToText(id))).array))
      .set("lastSyncedAt", lastSyncedAt);

    return j;
  }
}
