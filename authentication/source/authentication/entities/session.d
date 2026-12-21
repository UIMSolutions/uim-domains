/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.identities.authentication.entities.session;

import uim.identities.authentication;
import uim.foundation.core.enumerations.conversion : enumText;
import uim.foundation.core.datatypes.uuids.nulls : NULLID;

mixin(ShowModule!());

@safe:

/// Authenticated (SSO) session.
struct IASession {
  mixin EntityMixin!SessionId;

  UserId userId = UserId(NULLID);
  ApplicationId applicationId = ApplicationId(NULLID);
  AuthMethod authMethod = AuthMethod.form;
  MfaType mfaUsed = MfaType.none;
  string ipAddress;
  string userAgent;
  RiskLevel riskLevel = RiskLevel.low;
  long expiresAt;
  bool revoked;

  bool isExpired(long now) const {
    return expiresAt > 0 && expiresAt <= now;
  }

  bool isActive(long now) const {
    return !revoked && !isExpired(now);
  }

  Json toJson() const {
    return entityToJson
      .set("userId", userId.value)
      .set("applicationId", applicationId.value)
      .set("authMethod", enumText(authMethod))
      .set("mfaUsed", enumText(mfaUsed))
      .set("ipAddress", ipAddress)
      .set("userAgent", userAgent)
      .set("riskLevel", enumText(riskLevel))
      .set("expiresAt", expiresAt)
      .set("revoked", revoked);
  }
}
