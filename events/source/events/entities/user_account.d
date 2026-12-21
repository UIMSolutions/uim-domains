/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// A user of the built-in login (authMode "jwt"). The id is the user name.
/// Only a salted password hash is stored; the scopes come from the assigned
/// roles. Repeated failed logins lock the account for a while.
module uim.domains.events.entities.user_account;

import uim.domains.events;
import uim.foundation.core.datatypes.identifiers.helper;

mixin(ShowModule!());

@safe:

/// Languages of the UI and of the messages.
enum string[] supportedLanguages = ["en", "de"];

struct UserAccount {
  mixin TenantEntity!UserAccountId;

  string displayName;
  string email;
  string language = "en"; /// preferred UI language (en, de)
  string passwordHash; /// "pbkdf2-sha256$<iterations>$<salt>$<hash>" (never exposed)
  string[] roles; /// role ids
  bool locked; /// locked by an administrator
  int failedLogins;
  long lockedUntil; /// temporary lock after too many failed logins (std time)
  long lastLoginAt;

  bool isLockedAt(long now) const {
    return locked || lockedUntil > now;
  }

  bool hasRole(string role) const {
    return roles.canFind(role);
  }

  /// Count a failed login; lock for lockSeconds after maxFailures.
  void recordFailure(long now, int maxFailures, long lockSeconds) {
    failedLogins++;
    if (maxFailures > 0 && failedLogins >= maxFailures) {
      lockedUntil = plusSeconds(now, lockSeconds);
      failedLogins = 0;
    }
  }

  void recordSuccess(long now) {
    failedLogins = 0;
    lockedUntil = 0;
    lastLoginAt = now;
  }

  void validate() const {
    requireId(id, "userName");
    requireMaxLength(displayName, 256, "displayName");
    requireEmail(email);
    if (!supportedLanguages.canFind(language))
      throw EventMeshException.invalid("error.invalidValue", "@field.language", language, supportedLanguages.join(", "));
    if (passwordHash.length == 0)
      throw EventMeshException.invalid("error.required", "@field.password");
    if (roles.length == 0)
      throw EventMeshException.invalid("error.userRoles");
    foreach (r; roles)
      requireId(r, "roleId");
  }
}

/// Password policy: at least minLength characters, not only digits.
void requirePasswordStrength(string password, size_t minLength) {
  if (password.walkLength < minLength)
    throw EventMeshException.invalid("error.passwordLength", minLength.to!string);
  if (password.all!(c => c >= '0' && c <= '9'))
    throw EventMeshException.invalid("error.passwordDigits");
  if (password.length > 1024)
    throw EventMeshException.invalid("error.passwordLong");
}

///
unittest {
  UserAccount u;
  u.id = UserAccountId.fromValue("ada");
  u.passwordHash = "x";
  assert(failsWith(EventMeshErrorKind.invalid, () { u.validate(); }), "role required");
  u.roles = ["Administrator"];
  u.email = "ada@example.com";
  u.validate();
  u.language = "fr";
  assert(failsWith(EventMeshErrorKind.invalid, () { u.validate(); }));
  u.language = "de";
  assert(u.hasRole("Administrator") && !u.isLockedAt(1));
  foreach (_; 0 .. 3)
    u.recordFailure(100, 3, 60);
  assert(u.isLockedAt(100) && !u.isLockedAt(plusSeconds(100, 61)) && u.failedLogins == 0);
  u.recordSuccess(200);
  assert(!u.isLockedAt(200) && u.lastLoginAt == 200);
  assert(failsWith(EventMeshErrorKind.invalid, () { requirePasswordStrength("short", 8); }));
  assert(failsWith(EventMeshErrorKind.invalid, () { requirePasswordStrength("12345678", 8); }));
  assert(failsWith(EventMeshErrorKind.invalid, () { requireEmail("ada@example"); }));
  requirePasswordStrength("correct horse", 8);
}
