// SPDX-License-Identifier: Apache-2.0
module uim.domains.procurement;

import std.string : strip;
import uim.domains.domain.valueobjects.money : Money;
import uim.domains.domain.types.ids.user : UserId;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.foundation.core.typedidentifier : ULongId;
import uim.foundation.core.validation : ValidationResult;
import uim.domains.businesspartner : BusinessPartnerId;
import uim.domains.product : ProductId;
import uim.domains.domain.snapshots : requireSnapshotId;
public import uim.domains.domain.snapshots : validateSnapshot, validatedSnapshot, createSnapshotEvent;

import uim.foundation.core.typedidentifier : StringId;
import uim.domains.measurement : MeasuredQuantity;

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

alias PurchaseOrderId = StringId!"uim.domains.procurement.PurchaseOrder";

enum PurchaseState { unset, draft, approved, ordered, partiallyDelivered, delivered, closed, cancelled }
enum PurchaseAction { unset, create, approve, place, close, cancel }

/// Delivery states are observations. Only explicit business actions are accepted here.
/// An unset result denotes an invalid transition.
PurchaseState nextPurchaseState(PurchaseState current, PurchaseAction action) pure nothrow @nogc {
    alias S = PurchaseState;
    alias A = PurchaseAction;
    switch (action) {
        case A.create: return current == S.unset ? S.draft : S.unset;
        case A.approve: return current == S.draft ? S.approved : S.unset;
        case A.place: return current == S.approved ? S.ordered : S.unset;
        case A.close: return current == S.delivered ? S.closed : S.unset;
        case A.cancel:
            return current == S.draft || current == S.approved || current == S.ordered
                ? S.cancelled : S.unset;
        default: return S.unset;
    }
}

unittest {
    alias S = PurchaseState;
    alias A = PurchaseAction;
    foreach (state; [S.closed, S.cancelled, S.partiallyDelivered])
        foreach (action; [A.create, A.approve, A.place, A.close, A.cancel])
            assert(nextPurchaseState(state, action) == S.unset);
    assert(nextPurchaseState(S.draft, A.cancel) == S.cancelled);
    assert(nextPurchaseState(S.approved, A.cancel) == S.cancelled);
    assert(nextPurchaseState(S.delivered, A.cancel) == S.unset);
    assert(nextPurchaseState(S.ordered, A.unset) == S.unset);
}

/// The enclosing order supplies tenant, supplier and order number.
struct OrderItem {
    PurchaseOrderLineId id;
    ProductId productId;
    MeasuredQuantity quantity;
}

private void validateOrderItems(ref ValidationResult result, const(OrderItem)[] items) {
    import std.conv : to;
    if (!items.length)
        result.addError("purchase.items.required", "items", "At least one item is required");
    bool[ulong] seen;
    foreach (i, ref item; items) {
        auto field = "items[" ~ i.to!string ~ "]";
        requireSnapshotId(result, item.id, field ~ ".id");
        if (item.id.isAssigned) {
            if (item.id.value in seen)
                result.addError("purchase.item.duplicate", field ~ ".id", "Duplicate item ID");
            seen[item.id.value] = true;
        }
        requireSnapshotId(result, item.productId, field ~ ".productId");
        item.quantity.validate(result, field ~ ".quantity");
    }
}

alias RequisitionId = StringId!"uim.domains.procurement.Requisition";
enum RequisitionState { unset, submitted, approved, rejected, converted }
enum RequisitionDecision { unset, approve, reject }

/// The supplier is selected when converting the approved demand.
struct PurchaseRequisition {
    enum snapshotType = "procurement.PurchaseRequisition.snapshot";
    TenantId tenantId;
    RequisitionId id;
    UserId requester;
    immutable(OrderItem)[] items;

    void validateFields(ref ValidationResult result) const {
        requireSnapshotId(result, requester, "requester");
        if (requester.isAssigned && requester.value != requester.value.strip)
            result.addError("requisition.requester", "requester", "Use a canonical user ID");
        validateOrderItems(result, items);
    }
}

alias QuoteId = StringId!"uim.domains.procurement.SupplierQuote";
alias QuoteTotal = Money!6;

/// A firm total for the full requisition in its original line order.
struct SupplierQuote {
    enum snapshotType = "procurement.SupplierQuote.snapshot";
    TenantId tenantId;
    QuoteId id;
    RequisitionId requisitionId;
    BusinessPartnerId supplierId;
    immutable(OrderItem)[] items;
    QuoteTotal total;

    void validateFields(ref ValidationResult result) const {
        requireSnapshotId(result, requisitionId, "requisitionId");
        requireSnapshotId(result, supplierId, "supplierId");
        validateOrderItems(result, items);
        if (!total.isValid || total.amount.raw <= 0)
            result.addError("quote.total", "total", "A positive monetary total is required");
    }
}

enum InvoiceStanding { unknown, blocked, payable, credited }

alias SupplierInvoiceId = StringId!"uim.domains.procurement.SupplierInvoice";

/// One full invoice. Each line references its original purchase order line ID.
struct SupplierInvoice {
    enum snapshotType = "procurement.SupplierInvoice.snapshot";
    TenantId tenantId;
    SupplierInvoiceId id;
    PurchaseOrderId orderId;
    BusinessPartnerId supplierId;
    immutable(OrderItem)[] items;
    QuoteTotal total;

    void validateFields(ref ValidationResult result) const {
        requireSnapshotId(result, orderId, "orderId");
        requireSnapshotId(result, supplierId, "supplierId");
        validateOrderItems(result, items);
        if (id.isAssigned && id.value != id.value.strip)
            result.addError("invoice.id", "id", "Use a canonical invoice number");
        if (!total.isValid || total.amount.raw <= 0)
            result.addError("invoice.total", "total", "A positive monetary total is required");
    }
}

struct QuoteSelection {
    SupplierQuote quote;
    UserId buyer;
    string reason;
}

struct RequisitionRecord {
    PurchaseRequisition request;
    RequisitionState state;
    UserId reviewer;
    PurchaseOrderId orderId;
}

struct PurchaseOrder {
    enum snapshotType = "procurement.PurchaseOrder.snapshot";
    TenantId tenantId;
    PurchaseOrderId id;
    BusinessPartnerId supplierId;
    immutable(OrderItem)[] items;

    void validateFields(ref ValidationResult result) const {
        requireSnapshotId(result, supplierId, "supplierId");
        validateOrderItems(result, items);
    }
}

unittest {
    import uim.domains.measurement : Amount, StockUnit;
    import uim.foundation.core.clock : FixedClock;
    import uim.foundation.core.uuid : IIdGenerator;
    import std.datetime.systime : SysTime;
    final class Generator : IIdGenerator {
        override string newId() @safe { return "purchase-1"; }
    }
    auto t = TenantId("t");
    auto order = PurchaseOrder(t, PurchaseOrderId("00015"), BusinessPartnerId("00003"));
    assert(validatedSnapshot(t, order).isErr);
    auto first = OrderItem(PurchaseOrderLineId(0), ProductId("A"),
        MeasuredQuantity(StockUnit.kilogram, Amount.fromRaw(125_000)));
    auto second = OrderItem(PurchaseOrderLineId(1), ProductId("B"),
        MeasuredQuantity(StockUnit.piece, Amount.fromRaw(2_000_000)));
    auto rows = [first, second];
    order.items = rows.idup;
    auto event = createSnapshotEvent(t, order, 1, new FixedClock(SysTime.init), new Generator).value();
    rows[0].productId = ProductId("changed");
    assert(event.payload.items.length == 2 && event.payload.items[0].productId.value == "A");
    assert(validatedSnapshot(TenantId("other"), order).isErr);
    second.id = first.id;
    second.quantity.amount = Amount.init;
    order.items = [first, second].idup;
    auto issues = validateSnapshot(t, order).issues;
    assert(issues.length == 2 && issues[0].code == "purchase.item.duplicate");
    assert(issues[1].field == "items[1].quantity");
}
