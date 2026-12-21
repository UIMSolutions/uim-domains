/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.directory.entities.api_client;

import uim.domain;
import uim.domains.directory;
import std.internal.entropy;
import std.datetime;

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


  /// True if the client has an expiry date that lies before `now`.
  bool isExpired() nothrow {
    return isExpiredAt(Clock.currTime());
  }

  /// `expiresAt` unset (SysTime.init) means the client never expires.
  bool isExpiredAt(SysTime now) pure nothrow const {
    return expiresAt != SysTime.init && expiresAt <= now;
  }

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
    result.entityFromJson(json);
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

///
unittest {
  auto now = SysTime(DateTime(2026, 1, 1, 12, 0, 0), UTC());
  auto c = ApiClient(TenantId.fromValue("t1"));
  assert(!c.isExpiredAt(now));
  c.expiresAt = now - dur!"days"(1);
  assert(c.isExpiredAt(now));
  c.expiresAt = now + dur!"days"(1);
  assert(!c.isExpiredAt(now));
}
