// SPDX-License-Identifier: Apache-2.0
module uim.domains.inventory;

import std.string : strip;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.foundation.core.typedidentifier : TypedIdentifier;
import uim.foundation.core.validation : ValidationResult;
public import uim.domains.domain.snapshots : validateSnapshot, validatedSnapshot, createSnapshotEvent;

import uim.domains.measurement : Amount, StockUnit, MeasuredQuantity;
import uim.foundation.core.errors : Outcome, ErrorContext;
import uim.domains.domain.validation : validatedDomainValue;

public import uim.domains.inventory.ledger;
public import uim.domains.inventory.planning;

@safe:

struct StockKey {
    enum isIdentifierKey = true;
    string warehouse;
    string productNumber;
    string batch;
    string serial;
    string plant;
    string storageLocation;
    string bin;
}

alias StockBalanceId = TypedIdentifier!("uim.domains.inventory.StockBalance", StockKey);

private void validateStockKey(const ref StockBalanceId id, ref ValidationResult result) {
    if (id.isAssigned) {
        auto key = id.value;
        if (key.plant != key.plant.strip || key.storageLocation != key.storageLocation.strip ||
            key.bin != key.bin.strip || (key.bin.length && !key.storageLocation.length) ||
            (key.storageLocation.length && !key.plant.length))
            result.addError("stock.address.invalid", "id", "Invalid plant, storage location or bin hierarchy");
        if (key.batch != key.batch.strip || key.serial != key.serial.strip)
            result.addError("stock.tracking.invalid", "id", "Tracking codes cannot have outer whitespace");
        if (key.warehouse.strip.length == 0)
            result.addError("stock.warehouse.required", "id.warehouse", "Warehouse is required");
        if (key.productNumber.strip.length == 0)
            result.addError("stock.product.required", "id.productNumber", "Product number is required");
    }
}

struct StockBalance {
    enum snapshotType = "inventory.StockBalance.snapshot";
    TenantId tenantId;
    StockBalanceId id;
    ulong onHand;
    ulong reserved;

    /// Additional field rules called by validateSnapshot after the tenant check.
    void validateFields(ref ValidationResult result) const {
        validateStockKey(id, result);
        if (id.isAssigned && id.value.serial.length && onHand > 1)
            result.addError("stock.serial.capacity", "onHand", "A serial identifies one piece");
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

enum StockAction { unset, receive, issue, reserve, release, issueReserved }

/// Aggregate reservation totals. Use InventoryLedger for order-specific allocations.
struct MeasuredStock {
    enum snapshotType = "inventory.MeasuredStock.snapshot";
    TenantId tenantId;
    StockBalanceId id;
    StockUnit unit;
    Amount onHand;
    Amount reserved;

    void validateFields(ref ValidationResult result) const {
        validateStockKey(id, result);
        MeasuredQuantity(unit, onHand).validate(result, "onHand", true);
        MeasuredQuantity(unit, reserved).validate(result, "reserved", true);
        if (id.isAssigned && id.value.serial.length &&
            (unit != StockUnit.piece || onHand.raw > 1_000_000))
            result.addError("stock.serial.capacity", "onHand", "A serial identifies one piece");
        if (reserved.raw > onHand.raw)
            result.addError("stock.reserved.excess", "reserved", "Reservations exceed stock on hand");
    }
}

/// Apply a single operation to a copy. No persistence or retries here.
Outcome!MeasuredStock applyStockAction(TenantId tenant, MeasuredStock stock,
    StockAction action, MeasuredQuantity quantity, ErrorContext context = ErrorContext.init) {
    auto result = validateSnapshot(tenant, stock);
    if (!result.isValid)
        return validatedDomainValue(stock, result, context);
    quantity.validate(result, "quantity");
    if (quantity.unit != stock.unit)
        result.addError("stock.unit.mismatch", "quantity", "Stock unit mismatch");
    if (!result.isValid)
        return validatedDomainValue(stock, result, context);

    const delta = quantity.amount.raw;
    const total = stock.onHand.raw;
    const held = stock.reserved.raw;
    switch (action) {
        case StockAction.receive:
            if (delta > long.max - total)
                result.addError("stock.overflow", "quantity", "Stock amount exceeds capacity");
            else
                stock.onHand = Amount.fromRaw(total + delta);
            break;
        case StockAction.issue:
        case StockAction.reserve:
            if (delta > total - held)
                result.addError("stock.unavailable", "quantity", "Insufficient available stock");
            else if (action == StockAction.issue)
                stock.onHand = Amount.fromRaw(total - delta);
            else
                stock.reserved = Amount.fromRaw(held + delta);
            break;
        case StockAction.release:
        case StockAction.issueReserved:
            if (delta > held)
                result.addError("stock.not_reserved", "quantity", "Insufficient reserved stock");
            else {
                stock.reserved = Amount.fromRaw(held - delta);
                if (action == StockAction.issueReserved)
                    stock.onHand = Amount.fromRaw(total - delta);
            }
            break;
        default:
            result.addError("stock.action.invalid", "action", "Unknown stock action");
    }
    if (result.isValid)
        stock.validateFields(result);
    return validatedDomainValue(stock, result, context);
}

unittest {
    auto t = TenantId("t");
    auto stock = MeasuredStock(t, StockBalanceId(StockKey("01", "00042")), StockUnit.kilogram);
    auto q = MeasuredQuantity(stock.unit, Amount.fromRaw(125_000));
    auto received = applyStockAction(t, stock, StockAction.receive, q).value();
    assert(stock.onHand.raw == 0 && received.onHand.raw == 125_000);
    auto held = applyStockAction(t, received, StockAction.reserve, q).value();
    assert(held.reserved.raw == 125_000);
    assert(applyStockAction(t, held, StockAction.issue, q).isErr);
    assert(applyStockAction(t, held, StockAction.reserve, q).isErr);
    auto released = applyStockAction(t, held, StockAction.release, q).value();
    assert(released.reserved.raw == 0 && released.onHand == received.onHand);
    assert(applyStockAction(t, released, StockAction.release, q).isErr);
    assert(applyStockAction(t, released, StockAction.issue, q).value().onHand.raw == 0);
    auto issued = applyStockAction(t, held, StockAction.issueReserved, q).value();
    assert(issued.onHand.raw == 0 && issued.reserved.raw == 0);
    assert(applyStockAction(t, issued, StockAction.issueReserved, q).isErr);
    assert(applyStockAction(TenantId("other"), stock, StockAction.receive, q).isErr);
    assert(applyStockAction(t, stock, StockAction.unset, q).isErr);
    stock.onHand = Amount.fromRaw(long.max);
    assert(applyStockAction(t, stock, StockAction.receive, q).isErr);
    q.unit = StockUnit.gram;
    assert(applyStockAction(t, received, StockAction.issue, q).isErr);
}
