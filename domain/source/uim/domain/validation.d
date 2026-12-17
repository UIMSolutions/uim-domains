// SPDX-License-Identifier: Apache-2.0
module uim.domain.validation;

import uim.foundation.core.validation : ValidationResult;
import uim.foundation.core.errors : Outcome, ErrorInfo, ErrorContext, tryValidationError;

/// A reusable, transport-neutral domain validation rule.
alias DomainRule(T) = void delegate(const ref T value, ref ValidationResult result) @safe;

/// Evaluate every rule in declaration order, accumulating all diagnostics.
/// Rules must be deterministic and must not mutate the input.
ValidationResult validateDomain(T)(const ref T value, scope const(DomainRule!T)[] rules) @safe {
    ValidationResult result;
    foreach (rule; rules) {
        if (rule is null) {
            result.addError("domains.validation.missing_rule", "", "Validation rule is missing");
            continue;
        }
        rule(value, result);
    }
    return result;
}

/// Convert a validated candidate into a Foundation outcome.
/// Warnings alone do not reject the candidate. Use validateDomain directly
/// when successful callers also need the warning diagnostics.
Outcome!T validateCandidate(T)(T candidate, scope const(DomainRule!T)[] rules,
                              ErrorContext context = ErrorContext.init) @safe {
    auto validation = validateDomain(candidate, rules);
    ErrorInfo error;
    if (tryValidationError(validation, error, context))
        return Outcome!T.err(error);
    return Outcome!T.ok(candidate);
}

@safe unittest {
    struct Product { string name; int quantity; }
    DomainRule!Product[] rules = [
        delegate(const ref Product p, ref ValidationResult result) @safe {
            if (p.name.length == 0)
                result.addError("product.name.required", "name", "Name is required");
        },
        delegate(const ref Product p, ref ValidationResult result) @safe {
            if (p.quantity < 0)
                result.addError("product.quantity.negative", "quantity", "Negative quantity");
            else if (p.quantity == 0)
                result.addWarning("product.quantity.zero", "quantity", "No stock");
        }
    ];
    auto invalid = Product("", -1);
    auto diagnostics = validateDomain(invalid, rules);
    assert(!diagnostics.isValid && diagnostics.issues.length == 2);
    auto rejected = validateCandidate(invalid, rules, ErrorContext("create", "request-1"));
    assert(rejected.isErr && rejected.error().issues.length == 2);
    assert(rejected.error().context.correlationId == "request-1");
    auto zero = Product("Example", 0);
    auto warning = validateDomain(zero, rules);
    assert(warning.isValid && warning.issues.length == 1);
    auto accepted = validateCandidate(zero, rules);
    assert(accepted.isOk && accepted.value().quantity == 0);
    DomainRule!Product[] missing = [null];
    assert(!validateDomain(zero, missing).isValid);
    assert(validateDomain(zero, null).isValid);
}
