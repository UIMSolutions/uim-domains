/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.authorization.entities.application;

import uim.domains.authorization;

import uim.foundation.core.validation : ValidationResult;
import uim.foundation.core.errors : Outcome, ErrorContext;
import uim.domains.domain.validation : validatedDomainValue;

mixin(ShowModule!());

@safe:

/// An application whose authorizations are managed by the service (AMS
/// "application"). Policies and APIs always belong to exactly one application.
struct ManagedApplication {
  mixin EntityMixin!ManagedApplicationId;

  string name; /// unique per tenant, e.g. "incident-management"
  string organizationId = "global";
  string description;

  void validate() const {
    checkFields(true);
  }

  /// Structural checks only. Policy evaluation remains a separate operation.
  ValidationResult validationResult() const {
    return checkFields(false);
  }

  private ValidationResult checkFields(bool legacy) const {
    ValidationResult result;
    if (name.strip.length == 0) {
      if (legacy)
        throw AuthorizationException.invalid("Application name is required");
      result.addError("authorization.application.name.required", "name",
          "Application name is required");
    }
    if (name.length > 128) {
      if (legacy)
        throw AuthorizationException.invalid("Application name exceeds 128 characters");
      result.addError("authorization.application.name.length", "name",
          "Application name exceeds 128 characters");
    }
    return result;
  }
}

/// Return a checked candidate without activating or assigning any policy.
Outcome!ManagedApplication validatedManagedApplication(ManagedApplication candidate, ErrorContext context = ErrorContext.init) {
  auto result = candidate.validationResult();
  return validatedDomainValue(candidate, result, context);
}

unittest {
  ManagedApplication candidate;
  auto rejected = validatedManagedApplication(candidate, ErrorContext("check", "authz-1"));
  assert(rejected.isErr && rejected.error().context.correlationId == "authz-1");
  auto issues = rejected.error().issues;
  assert(issues == candidate.validationResult().issues);
  assert(issues.length == 1 && issues[0].field == "name");
  assert(failsWith(AuthorizationErrorKind.invalid, () { candidate.validate(); }));
  candidate.name = "orders";
  candidate.validate();
  assert(validatedManagedApplication(candidate).isOk);
}
