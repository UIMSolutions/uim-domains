// SPDX-License-Identifier: Apache-2.0
module uim.domains.domain.entities.aggregate_repository;

import uim.foundation.core.option : Option;
import uim.foundation.core.errors : Outcome;

/// Explicitly distinguish absence from a repository failure.
alias AggregateLookup(T) = Outcome!(Option!T);

/// Transport-neutral, tenant-scoped persistence port.
/// Implementations must enforce tenant scope for every operation.
/// Expected persistence failures must be returned as valid ErrorInfo values.
/// Successful writes return true, or false for an unchanged operation.
/// A missing aggregate is a successful lookup containing Option.none,
/// not a persistence error. Never return an uninitialized Outcome.
interface IAggregateRepository(TEntity, TId, TTenantId) {
    AggregateLookup!TEntity find(TTenantId tenant, TId id);
    Outcome!bool save(TTenantId tenant, TEntity entity);
    Outcome!bool remove(TTenantId tenant, TId id);
}
///
unittest {
    import uim.foundation.core.identifiers : Id;
    import uim.foundation.core.errors : ErrorCode, ErrorInfo, ErrorCategory;

    alias Tenant = Id!"tenant";
    alias Key = Id!"aggregate";
    struct Aggregate { Key id; int quantity; }

    final class SampleRepository : IAggregateRepository!(Aggregate, Key, Tenant) {
        private Aggregate stored;
        private bool present;
        private Tenant owner;

        private static ErrorInfo denied() {
            ErrorCode code;
            ErrorInfo error;
            if (!ErrorCode.tryCreate("domains.repository.forbidden", code) ||
                !ErrorInfo.tryCreate(code, ErrorCategory.forbidden, "Invalid tenant scope", error))
                throw new Exception("Invalid repository error definition");
            return error;
        }

        AggregateLookup!Aggregate find(Tenant tenant, Key id) {
            alias R = AggregateLookup!Aggregate;
            if (tenant.isEmpty) return R.err(denied());
            if (!present || owner != tenant || stored.id != id)
                return R.ok(Option!Aggregate.none());
            return R.ok(Option!Aggregate.some(stored));
        }

        Outcome!bool save(Tenant tenant, Aggregate entity) {
            if (tenant.isEmpty || (present && owner != tenant))
                return Outcome!bool.err(denied());
            owner = tenant;
            stored = entity;
            present = true;
            return Outcome!bool.ok(true);
        }

        Outcome!bool remove(Tenant tenant, Key id) {
            if (tenant.isEmpty) return Outcome!bool.err(denied());
            if (!present || owner != tenant || stored.id != id)
                return Outcome!bool.ok(false);
            present = false;
            return Outcome!bool.ok(true);
        }
    }

    IAggregateRepository!(Aggregate, Key, Tenant) repo = new SampleRepository;
    auto tenant = Tenant("tenant-a");
    auto other = Tenant("tenant-b");
    auto key = Key("item-1");
    auto missing = repo.find(tenant, key);
    assert(missing.isOk && !missing.value().hasValue);
    assert(repo.save(tenant, Aggregate(key, 0)).isOk);
    auto found = repo.find(tenant, key);
    assert(found.isOk);
    auto item = found.value();
    assert(item.hasValue && item.get().quantity == 0);
    assert(!repo.find(other, key).value().hasValue);
    assert(repo.save(other, Aggregate(key, 1)).isErr);
    assert(!repo.remove(other, key).value());
    assert(repo.find(Tenant.init, key).isErr);
    assert(repo.remove(tenant, key).value());
    assert(!repo.find(tenant, key).value().hasValue);

    static assert(is(IAggregateRepository!(Aggregate, Key, Tenant)));
    class ReferenceAggregate {}
    static assert(is(IAggregateRepository!(ReferenceAggregate, Key, Tenant)));
}
