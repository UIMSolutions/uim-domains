// SPDX-License-Identifier: Apache-2.0
module uim.domains.domain.validation;

import uim.foundation.core.validation : ValidationResult;
import uim.foundation.core.errors : Outcome, ErrorInfo, ErrorContext, tryValidationError;

/// A reusable, read-only business rule. Implementations add all applicable
/// issues to the supplied result rather than throwing for expected violations.
interface IDomainRule(T) {
    void evaluate(const ref T candidate, ref ValidationResult result) const @safe;
}

/// Evaluate rules in order, preserving warnings and independent errors.
/// A null rule is a configuration/programming error, not a business violation.
ValidationResult validateDomain(T)(const ref T candidate,
                                   const(IDomainRule!T)[] rules) @safe {
    ValidationResult result;
    foreach (rule; rules) {
        if (rule is null)
            throw new Exception("Domain rule must not be null");
        rule.evaluate(candidate, result);
    }
    return result;
}

/// Convert business validation errors to a Foundation outcome.
/// Warning-only results permit the operation. Keep the original result
/// if the caller needs to present warnings on success.
Outcome!T validatedDomainValue(T)(T candidate, const ref ValidationResult result,
                                  ErrorContext context = ErrorContext.init) {
    ErrorInfo error;
    if (tryValidationError(result, error, context))
        return Outcome!T.err(error);
    return Outcome!T.ok(candidate);
}

/// Evaluate the rules and convert the candidate into a Foundation outcome.
/// Warnings alone do not reject the candidate. Use validateDomain directly
/// when successful callers also need the warning diagnostics.
Outcome!T validateCandidate(T)(T candidate, const(IDomainRule!T)[] rules,
                               ErrorContext context = ErrorContext.init) {
    auto validation = validateDomain(candidate, rules);
    return validatedDomainValue(candidate, validation, context);
}

@safe unittest {
    import uim.foundation.core.errors : ErrorCategory;
    import std.exception : assertThrown;
    struct Product {
        string name;
        int quantity;
    }
    final class NameRule : IDomainRule!Product {
        override void evaluate(const ref Product item,
                               ref ValidationResult result) const @safe {
            if (item.name.length == 0)
                result.addError("required", "name", "Name required");
            else if (item.name.length < 3)
                result.addWarning("short", "name", "Name is short");
        }
    }
    final class QuantityRule : IDomainRule!Product {
        override void evaluate(const ref Product item,
                               ref ValidationResult result) const @safe {
            if (item.quantity < 0)
                result.addError("negative", "quantity", "Quantity must be nonnegative");
        }
    }
    const(IDomainRule!Product) nameRule = new NameRule;
    const(IDomainRule!Product) quantityRule = new QuantityRule;
    const(IDomainRule!Product)[] rules = [nameRule, quantityRule];
    auto good = Product("Item", 0);
    auto clean = validateDomain(good, rules);
    assert(clean.isValid && clean.issues.length == 0);
    auto accepted = validatedDomainValue(good, clean);
    assert(accepted.isOk && accepted.value().quantity == 0);

    auto shortName = Product("A", 0);
    auto warnings = validateDomain(shortName, rules);
    assert(warnings.isValid && warnings.issues.length == 1);
    assert(validatedDomainValue(shortName, warnings).isOk);

    auto invalid = Product("", -1);
    auto failures = validateDomain(invalid, rules);
    assert(!failures.isValid && failures.issues.length == 2);
    auto rejected = validatedDomainValue(invalid, failures, ErrorContext("create", "test-1"));
    assert(rejected.isErr);
    auto error = rejected.error();
    assert(error.category == ErrorCategory.validation);
    assert(error.issues.length == 2 && error.context.correlationId == "test-1");

    assert(validateCandidate(good, rules).isOk);
    assert(validateCandidate(shortName, rules).isOk);
    auto refused = validateCandidate(invalid, rules, ErrorContext("create", "test-2"));
    assert(refused.isErr && refused.error().issues.length == 2);
    assert(refused.error().context.correlationId == "test-2");

    const(IDomainRule!Product)[] broken = [null];
    assertThrown!Exception(validateDomain(good, broken));
}
