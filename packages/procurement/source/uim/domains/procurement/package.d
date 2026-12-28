// SPDX-License-Identifier: Apache-2.0
module uim.domains.procurement;

import std.string : strip;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.foundation.core.typedidentifier : ULongId;
import uim.foundation.core.validation : ValidationResult;
import uim.domains.businesspartner : BusinessPartnerId;
import uim.domains.product : ProductId;
import uim.domains.domain.snapshots : requireSnapshotId;
public import uim.domains.domain.snapshots : validateSnapshot, validatedSnapshot, createSnapshotEvent;

@safe:

alias PurchaseOrderLineId = ULongId!("uim.domains.procurement.PurchaseOrderLine");

struct PurchaseOrderLine {
    enum snapshotType = "procurement.PurchaseOrderLine.snapshot";
    TenantId tenantId;
    PurchaseOrderLineId id;
    string orderNumber;
    BusinessPartnerId supplierId;
    ProductId productId;
    ulong quantity;

    /// Additional field rules called by validateSnapshot after the tenant check.
    void validateFields(ref ValidationResult result) const {
        if (orderNumber.strip.length == 0)
            result.addError("purchase.order.required", "orderNumber", "Order number is required");
        requireSnapshotId(result, supplierId, "supplierId");
        requireSnapshotId(result, productId, "productId");
        if (quantity == 0)
            result.addError("purchase.quantity.positive", "quantity", "Quantity must be positive");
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
    auto candidate = PurchaseOrderLine(tenant, PurchaseOrderLineId(0), "PO-01", BusinessPartnerId("00017"), ProductId("00042"), 2);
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
    assert(event.eventType == PurchaseOrderLine.snapshotType && event.aggregateRevision == 2);
    static assert(!is(ProductId == BusinessPartnerId));
    assert(event.aggregateId.value == 0);
    candidate.quantity = 0;
    candidate.supplierId = BusinessPartnerId.init;
    candidate.productId = ProductId.init;
    assert(validateSnapshot(tenant, candidate).issues.length == 3);
    assert(createSnapshotEvent(tenant, candidate, 3, clock, generator).isErr);
    assert(generator.calls == 1 && event.payload.id == event.aggregateId);
    candidate.id = PurchaseOrderLineId.init;
    assert(validateSnapshot(tenant, candidate).issues[0].field == "id");
}
