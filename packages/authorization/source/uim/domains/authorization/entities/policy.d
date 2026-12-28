/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.authorization.entities.policy;

import uim.domains.authorization;

import uim.foundation.core.validation : ValidationResult;
import uim.foundation.core.errors : Outcome, ErrorContext;
import uim.domains.domain.validation : validatedDomainValue;

mixin(ShowModule!());

@safe:

/// An authorization policy: grants `action` on `resource` of an application,
/// optionally restricted by attribute conditions (all must match).
///
/// Business rules:
///  - resource and action are required; "*" is a wildcard, "Sales*" a prefix
///  - base policies are application templates: resource, action and
///    conditions are fixed (derive a custom policy to restrict them)
///  - disabled policies never grant access
struct AuthorizationPolicy {
  mixin EntityMixin!PolicyId;

  ManagedApplicationId applicationId;
  string name; /// unique per application
  string description;
  string resource;
  string action;
  PolicyCondition[] conditions;
  PolicyKind kind = PolicyKind.custom;
  PolicyStatus status = PolicyStatus.active;

  bool isBase() const {
    return kind == PolicyKind.base;
  }

  bool isActive() const {
    return status == PolicyStatus.active;
  }

  void enable() {
    if (isActive)
      throw AuthorizationException.ruleViolation("Policy '" ~ name ~ "' is already active");
    status = PolicyStatus.active;
  }

  void disable() {
    if (!isActive)
      throw AuthorizationException.ruleViolation("Policy '" ~ name ~ "' is already disabled");
    status = PolicyStatus.disabled;
  }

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
      result.addError("authorization.policy.applicationId.required", "applicationId",
          "applicationId is required");
    }
    if (name.strip.length == 0) {
      if (legacy)
        throw AuthorizationException.invalid("Policy name is required");
      result.addError("authorization.policy.name.required", "name",
          "Policy name is required");
    }
    if (resource.strip.length == 0) {
      if (legacy)
        throw AuthorizationException.invalid("Policy resource is required");
      result.addError("authorization.policy.resource.required", "resource",
          "Policy resource is required");
    }
    if (action.strip.length == 0) {
      if (legacy)
        throw AuthorizationException.invalid("Policy action is required");
      result.addError("authorization.policy.action.required", "action",
          "Policy action is required");
    }
    foreach (c; conditions) {
      if (c.attribute.strip.length == 0) {
        if (legacy)
          throw AuthorizationException.invalid("Condition attribute is required");
        result.addError("authorization.policy.conditions.attribute.required", "conditions.attribute",
            "Condition attribute is required");
      }
      if (c.operator != ConditionOperator.exists && c.value.length == 0) {
        if (legacy)
          throw AuthorizationException.invalid("Condition on '" ~ c.attribute ~ "' needs a value");
        result.addError("authorization.policy.conditions.value.required", "conditions.value",
            "Condition value is required");
      }
    }
    return result;
  }
}

///
unittest {
  mixin(ShowTest!("AuthorizationPolicy"));

  AuthorizationPolicy p;
  p.applicationId = ManagedApplicationId("app");
  p.name = "reader";
  p.resource = "*";
  p.action = "Read";
  p.validate();
  p.disable();
  assert(!p.isActive);
  assert(failsWith(AuthorizationErrorKind.ruleViolation, () { p.disable(); }));
  p.enable();
  p.conditions = [PolicyCondition("country", ConditionOperator.eq, "")];
  assert(failsWith(AuthorizationErrorKind.invalid, () { p.validate(); }));
}

/// Return a checked candidate without activating or assigning any policy.
Outcome!AuthorizationPolicy validatedAuthorizationPolicy(AuthorizationPolicy candidate, ErrorContext context = ErrorContext.init) {
  auto result = candidate.validationResult();
  return validatedDomainValue(candidate, result, context);
}

unittest {
  AuthorizationPolicy candidate;
  candidate.conditions = [PolicyCondition("private-attribute", ConditionOperator.eq, "")];
  auto rejected = validatedAuthorizationPolicy(candidate, ErrorContext("check", "authz-1"));
  assert(rejected.isErr && rejected.error().context.correlationId == "authz-1");
  auto issues = rejected.error().issues;
  assert(issues == candidate.validationResult().issues);
  assert(issues.length == 5 && issues[0].field == "applicationId");
  assert(failsWith(AuthorizationErrorKind.invalid, () { candidate.validate(); }));
  assert(issues[$ - 1].message == "Condition value is required");
  candidate.applicationId = ManagedApplicationId("app");
  candidate.name = "reader";
  candidate.resource = "orders";
  candidate.action = "read";
  candidate.conditions = [PolicyCondition("country", ConditionOperator.exists, "")];
  candidate.validate();
  assert(validatedAuthorizationPolicy(candidate).isOk);
}
