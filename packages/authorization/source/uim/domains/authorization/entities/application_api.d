/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.authorization.entities.application_api;

import uim.domains.authorization;

import uim.foundation.core.validation : ValidationResult;
import uim.foundation.core.errors : Outcome, ErrorContext;
import uim.domains.domain.validation : validatedDomainValue;

mixin(ShowModule!());

@safe:

/// An API of an application (endpoint + operations) that policies protect.
struct ApplicationApi {
  mixin EntityMixin!ApplicationApiId;

  ManagedApplicationId applicationId;
  string name; /// unique per application
  string endpoint; /// e.g. "/odata/v4/incidents"
  string[] operations; /// e.g. ["Read", "Create", "Update"]

  void validate() const {
    checkFields(true);
  }

  /// Structural checks only. Policy evaluation remains a separate operation.
  ValidationResult validationResult() const {
    return checkFields(false);
  }

  private ValidationResult checkFields(bool legacy) const {
    ValidationResult result;
    if (applicationId.isNull) {
      if (legacy)
        throw AuthorizationException.invalid("applicationId is required");
      result.addError("authorization.application_api.applicationId.required", "applicationId",
          "applicationId is required");
    }
    if (name.strip.length == 0) {
      if (legacy)
        throw AuthorizationException.invalid("API name is required");
      result.addError("authorization.application_api.name.required", "name",
          "API name is required");
    }
    if (endpoint.strip.length == 0) {
      if (legacy)
        throw AuthorizationException.invalid("API endpoint is required");
      result.addError("authorization.application_api.endpoint.required", "endpoint",
          "API endpoint is required");
    }
    return result;
  }
}

/// Return a checked candidate without activating or assigning any policy.
Outcome!ApplicationApi validatedApplicationApi(ApplicationApi candidate, ErrorContext context = ErrorContext.init) {
  auto result = candidate.validationResult();
  return validatedDomainValue(candidate, result, context);
}

unittest {
  ApplicationApi candidate;
  auto rejected = validatedApplicationApi(candidate, ErrorContext("check", "authz-1"));
  assert(rejected.isErr && rejected.error().context.correlationId == "authz-1");
  auto issues = rejected.error().issues;
  assert(issues == candidate.validationResult().issues);
  assert(issues.length == 3 && issues[0].field == "applicationId");
  assert(failsWith(AuthorizationErrorKind.invalid, () { candidate.validate(); }));
  candidate.applicationId = ManagedApplicationId("app");
  candidate.name = "orders";
  candidate.endpoint = "/orders";
  candidate.validate();
  assert(validatedApplicationApi(candidate).isOk);
}
