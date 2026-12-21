/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.services.password_policy;

import std.algorithm : any;
import std.ascii : isAlpha, isDigit;

@safe:

struct PasswordPolicy {
  enum size_t minLength = 8;
  enum int maxFailedLogins = 5;
  enum long lockMillis = 15 * 60 * 1000;

  /// Problems with a new password (empty = acceptable).
  static string[] problems(string password) pure {
    string[] errors;
    if (password.length < minLength)
      errors ~= "password must have at least 8 characters";
    if (!password.any!isAlpha || !password.any!isDigit)
      errors ~= "password must contain letters and digits";
    return errors;
  }
}

///
unittest {
  assert(PasswordPolicy.problems("short1").length == 1);
  assert(PasswordPolicy.problems("longenough").length == 1);
  assert(PasswordPolicy.problems("longenough1").length == 0);
}
