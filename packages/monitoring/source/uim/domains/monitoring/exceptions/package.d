/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Business exceptions. The presentation layer maps them to HTTP status codes.
module uim.domains.monitoring.exceptions;

@safe:

/// Base class of all business errors.
class DomainException : Exception {
  this(string msg, string file = __FILE__, size_t line = __LINE__) pure nothrow {
    super(msg, file, line);
  }
}

/// Input violates a business rule (→ 400).
class ValidationException : DomainException {
  string[] errors;

  this(string[] errors, string file = __FILE__, size_t line = __LINE__) pure nothrow {
    import std.array : join;

    this.errors = errors;
    super(errors.join("; "), file, line);
  }

  this(string error, string file = __FILE__, size_t line = __LINE__) pure nothrow {
    this([error], file, line);
  }
}

/// Entity does not exist in the caller's tenant (→ 404).
class NotFoundException : DomainException {
  this(string what, string id, string file = __FILE__, size_t line = __LINE__) pure nothrow {
    super(what ~ " '" ~ id ~ "' not found", file, line);
  }
}

/// Unique constraint or state conflict (→ 409).
class ConflictException : DomainException {
  this(string msg, string file = __FILE__, size_t line = __LINE__) pure nothrow {
    super(msg, file, line);
  }
}

/// Missing, invalid or expired credentials / token (→ 401).
class AuthenticationException : DomainException {
  this(string msg = "Authentication required", string file = __FILE__, size_t line = __LINE__) pure nothrow {
    super(msg, file, line);
  }
}

/// Authenticated, but the required scope is missing (→ 403).
class AccessDeniedException : DomainException {
  this(string msg = "Insufficient scope", string file = __FILE__, size_t line = __LINE__) pure nothrow {
    super(msg, file, line);
  }
}
