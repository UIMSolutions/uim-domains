// SPDX-License-Identifier: Apache-2.0
module uim.domains.inventory.ledger;

import std.string : strip;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.domains.domain.validation : validatedDomainValue;
import uim.domains.inventory : MeasuredStock, StockBalanceId, StockAction, applyStockAction;
import uim.domains.measurement : MeasuredQuantity;
import uim.foundation.core.errors : Outcome, ErrorContext;
import uim.foundation.core.typedidentifier : StringId;
import uim.foundation.core.validation : ValidationResult;

@safe:

alias MaterialDocumentId = StringId!"uim.domains.inventory.MaterialDocument";
alias OrderReference = StringId!"uim.domains.inventory.OrderReference";

enum Movement { unset, receipt, issue, transfer, reserve, release, consume }

/// A reversal retains the original movement and quantity. Its sign is inverted.
struct MaterialDocument {
    TenantId tenantId;
    MaterialDocumentId id;
    Movement movement;
    StockBalanceId stockId;
    MeasuredQuantity quantity;
    StockBalanceId destination;
    OrderReference order;
    MaterialDocumentId reservation;
    MaterialDocumentId reverses;
}

/// One tenant per ledger. The caller serializes writes and authorizes each operation.
final class InventoryLedger {
    private TenantId owner;
    private MeasuredStock[StockBalanceId] balances;
    private MaterialDocument[MaterialDocumentId] journal;
    private bool[MaterialDocumentId] closed;
    private bool[MaterialDocumentId] reversed;

    this(TenantId tenant) {
        if (!tenant.isAssigned || !tenant.value.strip.length)
            throw new Exception("Ledger tenant required");
        owner = tenant;
    }

    /// Return copies. A missing record or wrong scope clears the output.
    bool findStock(TenantId tenant, StockBalanceId id, out MeasuredStock stock) {
        if (tenant != owner || id !in balances) return false;
        stock = balances[id];
        return true;
    }

    bool findDocument(TenantId tenant, MaterialDocumentId id, out MaterialDocument doc) {
        if (tenant != owner || id !in journal) return false;
        doc = journal[id];
        return true;
    }

    private Outcome!MaterialDocument reject(string code, string field, ErrorContext context) {
        ValidationResult result;
        result.addError("inventory." ~ code, field, "Invalid inventory posting");
        return validatedDomainValue(MaterialDocument.init, result, context);
    }

    /// A reservation is identified by its own document ID.
    Outcome!MaterialDocument post(TenantId tenant, MaterialDocumentId id, Movement movement,
        StockBalanceId stock, MeasuredQuantity quantity,
        StockBalanceId destination = StockBalanceId.init, OrderReference order = OrderReference.init,
        ErrorContext context = ErrorContext.init) {
        if (tenant != owner)
            return reject("tenant.scope", "tenantId", context);
        if (movement != Movement.receipt && movement != Movement.issue &&
            movement != Movement.transfer && movement != Movement.reserve)
            return reject("movement.invalid", "movement", context);
        if ((movement == Movement.transfer) != destination.isAssigned)
            return reject("destination.invalid", "destination", context);
        if ((movement == Movement.reserve) != order.isAssigned ||
            (order.isAssigned && !order.value.strip.length))
            return reject("order.invalid", "order", context);
        return apply(MaterialDocument(owner, id, movement, stock, quantity, destination, order), context);
    }

    /// Release or consume the full quantity recorded on the original reservation.
    Outcome!MaterialDocument settle(TenantId tenant, MaterialDocumentId id,
        MaterialDocumentId reservation, OrderReference order, Movement movement,
        ErrorContext context = ErrorContext.init) {
        MaterialDocument original;
        if (!findDocument(tenant, reservation, original) || original.movement != Movement.reserve ||
            original.reverses.isAssigned || original.order != order ||
            reservation in closed || reservation in reversed)
            return reject("reservation.unavailable", "reservation", context);
        if (movement != Movement.release && movement != Movement.consume)
            return reject("settlement.invalid", "movement", context);
        return apply(MaterialDocument(owner, id, movement, original.stockId,
            original.quantity, StockBalanceId.init, order, reservation), context);
    }

    /// Reverse once against current balances, never by restoring an old snapshot.
    Outcome!MaterialDocument reverse(TenantId tenant, MaterialDocumentId id,
        MaterialDocumentId originalId, ErrorContext context = ErrorContext.init) {
        MaterialDocument doc;
        if (!findDocument(tenant, originalId, doc) || doc.reverses.isAssigned ||
            originalId in reversed || originalId in closed)
            return reject("reversal.unavailable", "reverses", context);
        doc.id = id;
        doc.reverses = originalId;
        return apply(doc, context);
    }

    private MeasuredStock current(StockBalanceId id, MeasuredQuantity quantity) {
        if (id in balances) return balances[id];
        return MeasuredStock(owner, id, quantity.unit);
    }

    private Outcome!MaterialDocument apply(MaterialDocument doc, ErrorContext context) {
        alias Result = Outcome!MaterialDocument;
        if (!doc.id.isAssigned || !doc.id.value.strip.length || doc.id in journal)
            return reject("document.invalid", "id", context);

        const undo = doc.reverses.isAssigned;
        auto source = doc.stockId;
        auto target = doc.destination;
        StockAction action;
        switch (doc.movement) {
            case Movement.receipt:
                action = undo ? StockAction.issue : StockAction.receive;
                break;
            case Movement.issue:
                action = undo ? StockAction.receive : StockAction.issue;
                break;
            case Movement.transfer:
                if (!source.isAssigned || !target.isAssigned || source == target ||
                    source.value.productNumber != target.value.productNumber)
                    return reject("transfer.invalid", "destination", context);
                if (undo) {
                    source = doc.destination;
                    target = doc.stockId;
                }
                action = StockAction.issue;
                break;
            case Movement.reserve:
                action = undo ? StockAction.release : StockAction.reserve;
                break;
            case Movement.release:
                action = undo ? StockAction.reserve : StockAction.release;
                break;
            case Movement.consume:
                action = undo ? StockAction.receive : StockAction.issueReserved;
                break;
            default:
                return reject("movement.invalid", "movement", context);
        }

        auto changed = applyStockAction(owner, current(source, doc.quantity), action, doc.quantity, context);
        if (changed.isErr) return Result.err(changed.error());
        if (undo && doc.movement == Movement.consume) {
            changed = applyStockAction(owner, changed.value(), StockAction.reserve, doc.quantity, context);
            if (changed.isErr) return Result.err(changed.error());
        }
        // Validate both legs on copies before updating either balance.
        if (doc.movement == Movement.transfer) {
            auto credited = applyStockAction(owner, current(target, doc.quantity),
                StockAction.receive, doc.quantity, context);
            if (credited.isErr) return Result.err(credited.error());
            balances[target] = credited.value();
        }
        balances[source] = changed.value();
        if (doc.reservation.isAssigned) {
            if (undo) closed.remove(doc.reservation);
            else closed[doc.reservation] = true;
        }
        if (undo) reversed[doc.reverses] = true;
        journal[doc.id] = doc;
        return Result.ok(doc);
    }
}

unittest {
    import uim.domains.inventory : StockKey;
    import uim.domains.measurement : StockUnit, Amount;
    alias Id = MaterialDocumentId;
    auto tenant = TenantId("t");
    auto other = TenantId("other");
    auto ledger = new InventoryLedger(tenant);
    auto a = StockBalanceId(StockKey("A", "00042"));
    auto b = StockBalanceId(StockKey("B", "00042"));
    auto c = StockBalanceId(StockKey("C", "00043"));
    auto q = MeasuredQuantity(StockUnit.kilogram, Amount.fromRaw(125_000));
    auto order = OrderReference("0001");
    MeasuredStock stock;
    MaterialDocument doc;

    assert(ledger.post(other, Id("in"), Movement.receipt, a, q).isErr);
    assert(ledger.post(tenant, Id("in"), Movement.receipt, a, q).isOk);
    assert(ledger.post(tenant, Id("in"), Movement.receipt, a, q).isErr);
    assert(!ledger.findDocument(other, Id("in"), doc));
    assert(ledger.post(tenant, Id("r"), Movement.reserve, a, q,
        StockBalanceId.init, order).isOk);
    assert(ledger.post(tenant, Id("move"), Movement.transfer, a, q, b).isErr);
    assert(ledger.reverse(tenant, Id("back"), Id("in")).isErr);
    assert(ledger.settle(tenant, Id("use"), Id("r"), OrderReference("2"), Movement.consume).isErr);
    assert(ledger.settle(tenant, Id("use"), Id("r"), order, Movement.consume).isOk);
    assert(ledger.settle(tenant, Id("again"), Id("r"), order, Movement.release).isErr);
    assert(ledger.reverse(tenant, Id("cancel"), Id("r")).isErr);
    assert(ledger.findStock(tenant, a, stock) && stock.onHand.raw == 0 && stock.reserved.raw == 0);
    assert(ledger.reverse(tenant, Id("undo-use"), Id("use")).isOk);
    assert(ledger.findStock(tenant, a, stock) && stock.reserved.raw == 125_000);
    assert(ledger.settle(tenant, Id("free"), Id("r"), order, Movement.release).isOk);
    assert(ledger.reverse(tenant, Id("undo-free"), Id("free")).isOk);
    assert(ledger.reverse(tenant, Id("cancel"), Id("r")).isOk);
    assert(ledger.settle(tenant, Id("late"), Id("r"), order, Movement.consume).isErr);

    assert(ledger.post(tenant, Id("move"), Movement.transfer, a, q, a).isErr);
    assert(ledger.post(tenant, Id("move"), Movement.transfer, a, q, c).isErr);
    assert(ledger.post(tenant, Id("move"), Movement.transfer, a, q, b).isOk);
    assert(ledger.findStock(tenant, a, stock) && stock.onHand.raw == 0);
    assert(ledger.findStock(tenant, b, stock) && stock.onHand.raw == 125_000);
    assert(ledger.post(tenant, Id("out"), Movement.issue, b, q).isOk);
    assert(ledger.reverse(tenant, Id("undo"), Id("move")).isErr);
    assert(ledger.reverse(tenant, Id("undo-out"), Id("out")).isOk);
    assert(ledger.reverse(tenant, Id("undo"), Id("move")).isOk);
    assert(ledger.reverse(tenant, Id("twice"), Id("move")).isErr);
    assert(ledger.reverse(tenant, Id("chain"), Id("undo")).isErr);
    assert(ledger.findDocument(tenant, Id("undo"), doc) && doc.reverses == Id("move"));
    assert(ledger.findDocument(tenant, Id("move"), doc) && !doc.reverses.isAssigned);
    assert(ledger.findStock(tenant, a, stock) && stock.onHand.raw == 125_000);
    assert(ledger.findStock(tenant, b, stock) && stock.onHand.raw == 0);

    auto limit = MeasuredQuantity(q.unit, Amount.fromRaw(long.max));
    assert(ledger.post(tenant, Id("fill"), Movement.receipt, b, limit).isOk);
    assert(ledger.post(tenant, Id("overflow"), Movement.transfer, a, q, b).isErr);
    assert(!ledger.findDocument(tenant, Id("overflow"), doc));
    assert(ledger.findStock(tenant, a, stock) && stock.onHand.raw == 125_000);
    assert(ledger.findStock(tenant, b, stock) && stock.onHand.raw == long.max);
    assert(ledger.reverse(tenant, Id("back"), Id("in")).isOk);
    assert(!ledger.findStock(other, a, stock) && !stock.id.isAssigned);
}
