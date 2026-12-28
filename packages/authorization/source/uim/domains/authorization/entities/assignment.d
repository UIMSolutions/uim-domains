/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.authorization.entities.assignment;

import uim.domains.authorization;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

import uim.foundation.core.validation : ValidationResult;
import uim.foundation.core.errors : Outcome, ErrorContext;
import uim.domains.domain.validation : validatedDomainValue;

mixin(ShowModule!());

@safe:

/// Assignment of a policy to a user or a group, optionally time bound.
struct PolicyAssignment {
  mixin EntityMixin!PolicyAssignmentId;

  PolicyId policyId;
  PrincipalType principalType = PrincipalType.user;
  string principalId; /// user id / login name or group name
  long validFrom; /// std time, 0 = immediately
  long validTo; /// std time, 0 = unlimited

  /// True if the assignment is in force at the given time.
  bool isEffective(long at) const {
    return (validFrom == 0 || validFrom <= at) && (validTo == 0 || at < validTo);
  }

  bool isExpired(long at) const {
    return validTo != 0 && at >= validTo;
  }

  /// True if the assignment applies to the principal (user id or one of its groups).
  bool appliesTo(string userId, const string[] groups) const {
    final switch (principalType) {
    case PrincipalType.user:
      return principalId == userId;
    case PrincipalType.group:
      return groups.canFind(principalId);
    }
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
    if (policyId.isNull) {
      if (legacy)
        throw AuthorizationException.invalid("policyId is required");
      result.addError("authorization.assignment.policyId.required", "policyId",
          "policyId is required");
    }
    if (principalId.strip.length == 0) {
      if (legacy)
        throw AuthorizationException.invalid("principalId is required");
      result.addError("authorization.assignment.principalId.required", "principalId",
          "principalId is required");
    }
    if (validFrom != 0 && validTo != 0 && validTo <= validFrom) {
      if (legacy)
        throw AuthorizationException.ruleViolation("validTo must be after validFrom");
      result.addError("authorization.assignment.interval.invalid", "validTo",
          "validTo must be after validFrom");
    }
    return result;
  }
}

///
unittest {
  mixin(ShowTest!("PolicyAssignment"));

  PolicyAssignment a;
  a.policyId = PolicyId("p");
  a.principalType = PrincipalType.group;
  a.principalId = "Support";
  a.validFrom = 100;
  a.validTo = 200;
  a.validate();
  assert(a.appliesTo("alice", ["Support"]) && !a.appliesTo("alice", []));
  assert(!a.isEffective(99) && a.isEffective(100) && !a.isEffective(200));
  assert(a.isExpired(200));
  a.validTo = 50;
  assert(failsWith(AuthorizationErrorKind.ruleViolation, () { a.validate(); }));
}

/// Return a checked candidate without activating or assigning any policy.
Outcome!PolicyAssignment validatedPolicyAssignment(PolicyAssignment candidate, ErrorContext context = ErrorContext.init) {
  auto result = candidate.validationResult();
  return validatedDomainValue(candidate, result, context);
}

unittest {
  PolicyAssignment candidate;
  candidate.validFrom = 20;
  candidate.validTo = 10;
  auto rejected = validatedPolicyAssignment(candidate, ErrorContext("check", "authz-1"));
  assert(rejected.isErr && rejected.error().context.correlationId == "authz-1");
  auto issues = rejected.error().issues;
  assert(issues == candidate.validationResult().issues);
  assert(issues.length == 3 && issues[0].field == "policyId");
  assert(failsWith(AuthorizationErrorKind.invalid, () { candidate.validate(); }));
  candidate.policyId = PolicyId("p");
  candidate.principalId = "group";
  assert(failsWith(AuthorizationErrorKind.ruleViolation, () { candidate.validate(); }));
  candidate.validTo = 21;
  candidate.validate();
  assert(validatedPolicyAssignment(candidate).isOk);
}
