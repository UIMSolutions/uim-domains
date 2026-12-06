/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.identities.directory.entities.api_client;

import uim.domain;
import uim.identities.directory;
import std.internal.entropy;

mixin(ShowModule!());

@safe:

/// A technical user for service-to-service access (client credentials).
/// Only a hash of the secret is stored; the secret is shown once on creation
/// and on rotation.
struct ApiClient {
  mixin EntityMixin!ApiClientId;

  string name; /// unique per tenant
  string description;
  string clientId; /// generated, unique
  string secretHash; /// never exposed
  string secretHint; /// last characters of the current secret
  string[] scopes;
  ApiClientStatus status = ApiClientStatus.active;
  SysTime expiresAt; /// 
  SysTime secretRotatedAt;
  SysTime lastUsedAt;

  Json toJson() const {
    return entityToJson()
      .set("name", name)
      .set("description", description)
      .set("clientId", clientId)
      .set("secretHint", secretHint)
      .set("scopes", scopes.toJson)
      .set("status", status.to!string())
      .set("expiresAt", expiresAt.toJson)
      .set("secretRotatedAt", secretRotatedAt.toJson)
      .set("lastUsedAt", lastUsedAt.toJson);
  }

  static ApiClient fromJsom(Json json) {
    auto result = ApiClient();
    result.entityFromJsom(json);
    result.name = json.getString("name");
    result.description = json.getString("description");
    result.clientId = json.getString("clientId");
    result.secretHint = json.getString("secretHint");
    result.scopes = json.getArray("scopes").map!getString.array;;
    result.status = json.getString("status").to!ApiClientStatus;
    result.expiresAt = SysTime.fromISOExtString(json.getString("expiresAt"));
    result.secretRotatedAt = SysTime.fromISOExtString(json.getString("secretRotatedAt"));
    result.lastUsedAt = SysTime.fromISOExtString(json.getString("lastUsedAt"));

    return result;
  }
}

/// True if the client has an expiry date that lies before `now`.
bool isExpiredAt(const ApiClient client, long now) pure nothrow {
  return client.expiresAt > 0 && client.expiresAt <= now;
}
///
unittest {
  auto c = ApiClient(TenantId("t1"));
  assert(!c.isExpiredAt(100));
  c.expiresAt = 50;
  assert(c.isExpiredAt(100) && !c.isExpiredAt(49));
}
