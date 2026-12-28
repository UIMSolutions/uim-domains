// SPDX-License-Identifier: Apache-2.0
module uim.domains.inventory;

import std.string : strip;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.foundation.core.typedidentifier : TypedIdentifier;
import uim.foundation.core.validation : ValidationResult;
public import uim.domains.domain.snapshots : validateSnapshot, validatedSnapshot, createSnapshotEvent;

@safe:

struct StockKey {
    enum isIdentifierKey = true;
    string warehouse;
    string productNumber;
}

alias StockBalanceId = TypedIdentifier!("uim.domains.inventory.StockBalance", StockKey);

struct StockBalance {
    enum snapshotType = "inventory.StockBalance.snapshot";
    TenantId tenantId;
    StockBalanceId id;
    ulong onHand;
    ulong reserved;

    /// Additional field rules called by validateSnapshot after the tenant check.
    void validateFields(ref ValidationResult result) const {
        if (id.isAssigned) {
            auto key = id.value;
            if (key.warehouse.strip.length == 0)
                result.addError("stock.warehouse.required", "id.warehouse", "Warehouse is required");
            if (key.productNumber.strip.length == 0)
                result.addError("stock.product.required", "id.productNumber", "Product number is required");
        }
        if (reserved > onHand)
            result.addError("stock.reserved.excess", "reserved", "Reservations exceed stock on hand");
    }
}

unittest {
    import std.datetime.systime : SysTime;
    import uim.foundation.core.clock : FixedClock;
    import uim.foundation.core.uuid : IIdGenerator;
    import uim.foundation.core.errors : ErrorContext;
    import uim.domains.domain.events : validateEvent;

    final class Generator : IIdGenerator {
        size_t calls;
        override string newId() @safe { ++calls; return "event-1"; }
    }
    auto tenant = TenantId("t1");
    auto candidate = StockBalance(tenant, StockBalanceId(StockKey("01", "00042")), 5, 5);
    auto generator = new Generator;
    auto clock = new FixedClock(SysTime.init);
    auto denied = createSnapshotEvent(TenantId("t2"), candidate, 1, clock, generator,
        ErrorContext("snapshot", "req-1"));
    assert(denied.isErr && denied.error().context.correlationId == "req-1");
    assert(denied.error().issues[0].code == "snapshot.tenant.scope");
    assert(createSnapshotEvent(tenant, candidate, 0, clock, generator).isErr);
    assert(generator.calls == 0);
    assert(validatedSnapshot(tenant, candidate).isOk);
    auto event = createSnapshotEvent(tenant, candidate, 2, clock, generator).value();
    assert(validateEvent(event).isValid && generator.calls == 1);
    assert(event.tenantId == tenant && event.aggregateId == candidate.id);
    assert(event.eventType == StockBalance.snapshotType && event.aggregateRevision == 2);
    assert(event.aggregateId.value.productNumber == "00042");
    assert(event.aggregateId != StockBalanceId(StockKey("02", "00042")));
    candidate.reserved = 6;
    assert(validatedSnapshot(tenant, candidate).isErr);
    candidate.id = StockBalanceId(StockKey("", " "));
    assert(validateSnapshot(tenant, candidate).issues.length == 3);
    assert(createSnapshotEvent(tenant, candidate, 3, clock, generator).isErr);
    assert(generator.calls == 1 && event.payload.id == event.aggregateId);
    candidate.id = StockBalanceId.init;
    assert(validateSnapshot(tenant, candidate).issues[0].field == "id");
}
