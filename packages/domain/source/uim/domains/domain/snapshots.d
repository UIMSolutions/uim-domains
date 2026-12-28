// SPDX-License-Identifier: Apache-2.0
module uim.domains.domain.snapshots;

import std.string : strip;
import uim.domains.domain.events : DomainEvent, createDomainEvent, DomainCorrelationId;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.domains.domain.validation : validatedDomainValue;
import uim.foundation.core.clock : IClock;
import uim.foundation.core.errors : Outcome, ErrorContext, ErrorInfo, tryValidationError;
import uim.foundation.core.uuid : IIdGenerator;
import uim.foundation.core.validation : ValidationResult;

@safe:

/// Require assigned keys, retaining numeric zero and significant leading zeros.
void requireSnapshotId(I)(ref ValidationResult result, const ref I id, string field) {
    bool missing = !id.isAssigned;
    static if (is(I.Representation == string))
        missing = missing || id.value.strip.length == 0;
    if (missing)
        result.addError("snapshot.id.required", field, "An identifier is required");
}

/// Supply the tenant resolved by the application independently of the payload.
ValidationResult validateSnapshot(T)(TenantId trustedTenant, const ref T candidate) {
    ValidationResult result;
    if (!trustedTenant.isAssigned || trustedTenant.value.strip.length == 0 ||
        candidate.tenantId != trustedTenant) {
        result.addError("snapshot.tenant.scope", "tenantId", "Invalid tenant scope");
        return result;
    }
    requireSnapshotId(result, candidate.id, "id");
    candidate.validateFields(result);
    return result;
}

Outcome!T validatedSnapshot(T)(TenantId trustedTenant, T candidate,
    ErrorContext context = ErrorContext.init) {
    auto result = validateSnapshot(trustedTenant, candidate);
    return validatedDomainValue(candidate, result, context);
}

alias SnapshotEvent(T) = DomainEvent!(T, typeof(T.init.id), TenantId);

/// Validate before generating metadata. Infrastructure exceptions propagate.
/// Payloads must be value snapshots without mutable shared state.
Outcome!(SnapshotEvent!T) createSnapshotEvent(T)(TenantId trustedTenant, T candidate,
    ulong revision, IClock clock, IIdGenerator generator,
    ErrorContext context = ErrorContext.init, DomainCorrelationId correlation = DomainCorrelationId.init) {
    alias Result = Outcome!(SnapshotEvent!T);
    auto result = validateSnapshot(trustedTenant, candidate);
    if (revision == 0)
        result.addError("positive", "aggregateRevision", "Aggregate revision must be positive");
    ErrorInfo error;
    if (tryValidationError(result, error, context))
        return Result.err(error);
    return Result.ok(createDomainEvent(candidate, candidate.id, trustedTenant,
        T.snapshotType, 1, revision, clock, generator, correlation));
}
