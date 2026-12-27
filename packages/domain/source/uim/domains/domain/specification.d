// SPDX-License-Identifier: Apache-2.0
module uim.domains.domain.specification;

import uim.foundation.oop.specification : Specification;
import uim.foundation.core.validation : ValidationResult, ValidationIssue, ValidationSeverity;

/// Evaluate an existing Foundation specification and append a diagnostic
/// on failure. Predicate exceptions propagate; they are programming or
/// infrastructure failures rather than expected business violations.
/// Foundation predicates are not @safe, so neither is this adapter.
/// No change to the safety contract of IDomainRule.
void checkSpecification(T)(T candidate, Specification!T specification,
                           ref ValidationResult result, ValidationIssue issue) {
    if (!specification.isAssigned())
        throw new Exception("Domain specification must be assigned");
    if (issue.code.length == 0 || issue.message.length == 0 ||
        (issue.severity != ValidationSeverity.error &&
         issue.severity != ValidationSeverity.warning))
        throw new Exception("Invalid specification diagnostic");
    if (!specification.isSatisfiedBy(candidate))
        result.add(issue);
}
///
unittest {
    import std.exception : assertThrown;
    import uim.domains.domain.validation : validatedDomainValue;
    import uim.foundation.core.errors : ErrorContext, ErrorCategory;

    struct Product { int available; bool enabled; }
    auto stock = Specification!Product((Product p) => p.available > 0);
    auto enabled = Specification!Product((Product p) => p.enabled);
    auto orderable = stock.andAlso(enabled);
    auto issue = ValidationIssue("product.not_orderable", "", "Product is not orderable");
    ValidationResult valid;
    checkSpecification(Product(2, true), orderable, valid, issue);
    assert(valid.isValid && valid.issues.length == 0);

    ValidationResult invalid;
    checkSpecification(Product(0, true), orderable, invalid, issue);
    assert(!invalid.isValid && invalid.issues.length == 1);
    auto failure = validatedDomainValue(Product(0, true), invalid,
        ErrorContext("order", "request-1"));
    assert(failure.isErr && failure.error().category == ErrorCategory.validation);
    assert(failure.error().context.correlationId == "request-1");

    ValidationResult warning;
    checkSpecification(Product(0, true), stock, warning,
        ValidationIssue("product.low_stock", "available", "No stock",
                        ValidationSeverity.warning));
    assert(warning.isValid && warning.issues.length == 1);
    assert(validatedDomainValue(Product(0, true), warning).isOk);
    assertThrown!Exception(checkSpecification(Product.init,
        Specification!Product.init, valid, issue));
    assertThrown!Exception(checkSpecification(Product.init, stock, valid,
        ValidationIssue.init));
    auto broken = Specification!Product((Product p) { throw new Exception("failure"); return false; });
    assertThrown!Exception(checkSpecification(Product.init, broken, valid, issue));
    assert(valid.issues.length == 0);
}
