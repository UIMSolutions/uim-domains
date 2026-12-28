// SPDX-License-Identifier: Apache-2.0
module uim.domains.product;

import std.string : strip;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.foundation.core.typedidentifier : StringId;
import uim.foundation.core.validation : ValidationResult;
public import uim.domains.domain.snapshots : validateSnapshot, validatedSnapshot, createSnapshotEvent;

@safe:

alias ProductId = StringId!("uim.domains.product.Product");

struct Product {
    enum snapshotType = "product.Product.snapshot";
    TenantId tenantId;
    ProductId id;
    string description;
    string baseUnit;

    /// Additional field rules called by validateSnapshot after the tenant check.
    void validateFields(ref ValidationResult result) const {
        if (description.strip.length == 0)
            result.addError("product.description.required", "description", "Description is required");
        if (baseUnit.strip.length == 0)
            result.addError("product.unit.required", "baseUnit", "Base unit is required");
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
    auto candidate = Product(tenant, ProductId("00042"), "Bolt", "EA");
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
    assert(event.eventType == Product.snapshotType && event.aggregateRevision == 2);
    assert(event.aggregateId.value == "00042");
    candidate.id = ProductId(" ");
    candidate.baseUnit = "";
    assert(validateSnapshot(tenant, candidate).issues.length == 2);
    assert(createSnapshotEvent(tenant, candidate, 3, clock, generator).isErr);
    assert(generator.calls == 1 && event.payload.id == event.aggregateId);
    candidate.id = ProductId.init;
    assert(validateSnapshot(tenant, candidate).issues[0].field == "id");
}
