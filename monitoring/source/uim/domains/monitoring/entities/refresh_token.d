/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.entities.refresh_token;

import uim.domains.monitoring.entities.base;
import uim.domains.monitoring.types;

@safe:

/// Server-side record of an issued refresh token (rotation + revocation).
///
/// Only the SHA-256 hash of the opaque token value is stored.
struct RefreshToken {
  mixin TenantScoped!RefreshTokenId;

  UserId userId = UserId(NULLID);
  string tokenHash;
  long expiresAt;
  bool revoked;
  /// Token that replaced this one on refresh (for reuse detection).
  RefreshTokenId replacedBy;
  string userAgent;
  string clientAddress;

  bool isUsable(long now) const {
    return !revoked && expiresAt > now;
  }
}
