// SPDX-License-Identifier: Apache-2.0
module uim.domains.inventory.ledger;

import std.string : strip;
import uim.domains.domain.types.ids.user : UserId;
import uim.domains.businesspartner : BusinessPartnerId;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.domains.domain.validation : validatedDomainValue;
import uim.domains.inventory : MeasuredStock, StockBalanceId, StockAction, applyStockAction;
import uim.domains.measurement : MeasuredQuantity, Amount, StockUnit;
import uim.domains.procurement : PurchaseOrder, PurchaseOrderLineId,
    PurchaseState, PurchaseAction, nextPurchaseState, PurchaseOrderId,
    QuoteId, SupplierQuote, QuoteSelection, SupplierInvoice, SupplierInvoiceId, InvoiceStanding, QuoteTotal,
    RequisitionId, PurchaseRequisition, RequisitionRecord, RequisitionState, RequisitionDecision;
import uim.domains.domain.snapshots : validateSnapshot;
import uim.foundation.core.errors : Outcome, ErrorContext;
import uim.foundation.core.typedidentifier : StringId;
import uim.foundation.core.validation : ValidationResult;

@safe:

alias MaterialDocumentId = StringId!"uim.domains.inventory.MaterialDocument";
alias OrderReference = StringId!"uim.domains.inventory.OrderReference";

/// Quantities and absolute tolerances use the order line's unit.
struct BillingLine {
    PurchaseOrderLineId id;
    MeasuredQuantity quantity;
    Amount tolerance;
}

struct BillingPart {
    immutable(BillingLine)[] lines;
    QuoteTotal total;
    QuoteTotal.Amount priceTolerance;
}

struct InvoiceBalance {
    QuoteTotal netInvoiced;
    QuoteTotal outstanding;
    QuoteTotal excess;
    size_t activeInvoices;
    bool paymentBlocked = true;
}

/// All evidence must be present. The default result blocks payment.
struct InvoiceMatch {
    bool orderEligible;
    bool supplierMatches;
    bool linesMatch;
    bool quantitiesMatch;
    bool fullyReceived;
    QuoteTotal expectedTotal;
    bool currencyMatches;
    bool priceMatches;
    bool duplicate;

    bool paymentBlocked() const {
        return !orderEligible || !supplierMatches || !linesMatch || !quantitiesMatch ||
            !fullyReceived || !expectedTotal.isValid || !currencyMatches || !priceMatches || duplicate;
    }
}

enum PurchaseMode { external, managed }

enum DeliveryState { unset, open, partial, complete }

struct DeliveryLineProgress {
    PurchaseOrderLineId line;
    MeasuredQuantity ordered;
    MeasuredQuantity received;
    MeasuredQuantity outstanding;
    DeliveryState state;
}

struct DeliveryProgress {
    DeliveryState state;
    DeliveryLineProgress[] lines;
}

alias CountId = StringId!"uim.domains.inventory.Count";
enum CountState { unset, open, counted, posted, cancelled }

struct PhysicalCount {
    CountId id;
    CountState state;
    MeasuredStock book;
    MaterialDocumentId baseline;
    Amount counted;
    MaterialDocumentId correction;
}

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
    PurchaseOrderLineId purchaseLine;
    CountId countId;
}

/// One tenant per ledger. The caller serializes writes and authorizes each operation.
final class InventoryLedger {
    private TenantId owner;
    private PhysicalCount[CountId] counts;
    private MaterialDocumentId[StockBalanceId] latest;
    private MeasuredStock[StockBalanceId] balances;
    private MaterialDocument[MaterialDocumentId] journal;
    private long[MaterialDocumentId] remaining;
    private struct SerialKey { string product; string serial; }
    private bool[SerialKey] registered;
    private struct Delivery {
        string product;
        MeasuredQuantity ordered;
        long received;
    }
    private string[string] supplierByOrder;
    private Delivery[ulong][string] deliveries;

    private static bool matchesTerms(Delivery prior, string product, MeasuredQuantity ordered) {
        return prior.product == product && prior.ordered.unit == ordered.unit &&
            prior.ordered.amount.raw == ordered.amount.raw;
    }
    private bool[MaterialDocumentId] reversed;

    private RequisitionRecord[RequisitionId] requisitions;

    bool findRequisition(TenantId tenant, RequisitionId id, out RequisitionRecord record) {
        if (tenant != owner || id !in requisitions) return false;
        record = requisitions[id];
        return true;
    }

    private static Outcome!RequisitionRecord requisitionError(string code, ErrorContext context) {
        ValidationResult result;
        result.addError("procurement.requisition." ~ code, "requisition", "Invalid request or decision");
        return validatedDomainValue(RequisitionRecord.init, result, context);
    }

    /// The caller resolves the actor independently of the submitted snapshot.
    Outcome!RequisitionRecord submitRequisition(TenantId tenant, PurchaseRequisition request,
        UserId actor, ErrorContext context = ErrorContext.init) {
        if (tenant != owner || actor != request.requester || request.id in requisitions)
            return requisitionError("submission", context);
        auto validation = validateSnapshot(tenant, request);
        if (!validation.isValid)
            return validatedDomainValue(RequisitionRecord.init, validation, context);
        auto record = RequisitionRecord(request, RequisitionState.submitted);
        requisitions[request.id] = record;
        return Outcome!RequisitionRecord.ok(record);
    }

    Outcome!RequisitionRecord decideRequisition(TenantId tenant, RequisitionId id,
        UserId reviewer, RequisitionDecision decision, ErrorContext context = ErrorContext.init) {
        RequisitionRecord record;
        if (!findRequisition(tenant, id, record) || record.state != RequisitionState.submitted ||
            !reviewer.isAssigned || !reviewer.value.length || reviewer.value != reviewer.value.strip ||
            reviewer == record.request.requester)
            return requisitionError("review", context);
        switch (decision) {
            case RequisitionDecision.approve: record.state = RequisitionState.approved; break;
            case RequisitionDecision.reject: record.state = RequisitionState.rejected; break;
            default: return requisitionError("decision", context);
        }
        record.reviewer = reviewer;
        requisitions[id] = record;
        return Outcome!RequisitionRecord.ok(record);
    }

    private SupplierQuote[][RequisitionId] quotes;
    private QuoteSelection[RequisitionId] selections;

    private static Outcome!SupplierQuote quoteError(string code, ErrorContext context) {
        ValidationResult result;
        result.addError("procurement.quote." ~ code, "quote", "Invalid quote or sourcing decision");
        return validatedDomainValue(SupplierQuote.init, result, context);
    }

    /// Keep a stable ascending price order. IDs are local to the requisition.
    Outcome!SupplierQuote submitQuote(TenantId tenant, SupplierQuote quote,
        ErrorContext context = ErrorContext.init) {
        auto id = quote.requisitionId;
        RequisitionRecord record;
        if (!findRequisition(tenant, id, record) || record.state != RequisitionState.approved ||
            id in selections)
            return quoteError("state", context);
        auto validation = validateSnapshot(tenant, quote);
        if (!validation.isValid)
            return validatedDomainValue(SupplierQuote.init, validation, context);
        if (quote.items != record.request.items)
            return quoteError("items", context);
        SupplierQuote[] prior;
        if (auto existing = id in quotes) prior = *existing;
        size_t position;
        foreach (ref other; prior) {
            if (other.id == quote.id || other.supplierId == quote.supplierId)
                return quoteError("duplicate", context);
            if (other.total.currencyCode != quote.total.currencyCode)
                return quoteError("currency", context);
            if (other.total.amount.raw <= quote.total.amount.raw) ++position;
        }
        quotes[id] = prior[0 .. position] ~ quote ~ prior[position .. $];
        return Outcome!SupplierQuote.ok(quote);
    }

    /// Return a detached comparison, including the original offers after conversion.
    SupplierQuote[] compareQuotes(TenantId tenant, RequisitionId id) {
        if (tenant != owner || id !in quotes) return null;
        return quotes[id].dup;
    }

    bool findSelection(TenantId tenant, RequisitionId id, out QuoteSelection selection) {
        if (tenant != owner || id !in selections) return false;
        selection = selections[id];
        return true;
    }

    Outcome!SupplierQuote selectQuote(TenantId tenant, RequisitionId id, QuoteId chosen,
        UserId buyer, string reason = "", ErrorContext context = ErrorContext.init) {
        RequisitionRecord record;
        if (!findRequisition(tenant, id, record) || record.state != RequisitionState.approved ||
            id in selections || id !in quotes)
            return quoteError("state", context);
        if (!buyer.isAssigned || !buyer.value.length || buyer.value != buyer.value.strip)
            return quoteError("buyer", context);
        auto offers = quotes[id];
        foreach (ref offer; offers) {
            if (offer.id != chosen) continue;
            if (offer.total.amount.raw > offers[0].total.amount.raw && !reason.strip.length)
                return quoteError("reason", context);
            selections[id] = QuoteSelection(offer, buyer, reason);
            return Outcome!SupplierQuote.ok(offer);
        }
        return quoteError("unknown", context);
    }

    /// A failed draft creation leaves the approved request available for retry.
    Outcome!PurchaseOrder convertRequisition(TenantId tenant, RequisitionId id,
        PurchaseOrderId orderId, BusinessPartnerId supplier, ErrorContext context = ErrorContext.init) {
        RequisitionRecord record;
        if (!findRequisition(tenant, id, record) || record.state != RequisitionState.approved)
            return Outcome!PurchaseOrder.err(requisitionError("conversion", context).error());
        if (id in quotes) {
            QuoteSelection selection;
            if (!findSelection(tenant, id, selection) || supplier != selection.quote.supplierId)
                return Outcome!PurchaseOrder.err(requisitionError("selection", context).error());
        }
        auto purchase = PurchaseOrder(tenant, orderId, supplier, record.request.items);
        auto created = transitionPurchase(tenant, purchase, PurchaseAction.create, context);
        if (created.isErr) return Outcome!PurchaseOrder.err(created.error());
        if (auto award = id in selections)
            agreedTotals[orderId] = award.quote.total;
        record.state = RequisitionState.converted;
        record.orderId = orderId;
        requisitions[id] = record;
        return Outcome!PurchaseOrder.ok(purchase);
    }

    private QuoteTotal[PurchaseOrderId] agreedTotals;
    private struct InvoiceKey { string supplier; string number; }
    private bool[InvoiceKey] invoiceNumbers;
    private SupplierInvoice[PurchaseOrderId] recordedInvoices;

    private static Outcome!InvoiceMatch invoiceError(string code, ErrorContext context) {
        ValidationResult result;
        result.addError("inventory.invoice." ~ code, "invoice", "Invoice cannot be matched or recorded");
        return validatedDomainValue(InvoiceMatch.init, result, context);
    }

    /// Check a candidate without reserving the order or the supplier invoice number.
    Outcome!InvoiceMatch matchInvoice(TenantId tenant, SupplierInvoice invoice,
        ErrorContext context = ErrorContext.init) {
        if (tenant != owner || !validateSnapshot(tenant, invoice).isValid)
            return invoiceError("invalid", context);
        auto result = evaluateInvoice(invoice, context);
        if (result.isErr) return result;
        auto report = result.value();
        auto key = InvoiceKey(invoice.supplierId.value, invoice.id.value);
        report.duplicate = (key in invoiceNumbers) !is null ||
            (invoice.orderId in recordedInvoices) !is null ||
            (invoice.orderId in billingPlans) !is null;
        return Outcome!InvoiceMatch.ok(report);
    }

    private Outcome!InvoiceMatch evaluateInvoice(SupplierInvoice invoice, ErrorContext context) {
        auto entry = invoice.orderId.value in orders;
        if (!entry) return invoiceError("unknown", context);
        auto purchase = entry.purchase;
        InvoiceMatch report;
        report.orderEligible = entry.phase == PurchaseState.ordered || entry.phase == PurchaseState.closed;
        report.supplierMatches = invoice.supplierId == purchase.supplierId;
        auto progress = deliveryProgress(owner, purchase, context);
        if (progress.isErr) return invoiceError("progress", context);
        report.fullyReceived = progress.value().state == DeliveryState.complete;

        // Both snapshots have unique line IDs. Invoice line ordering is immaterial.
        size_t[ulong] positions;
        foreach (i, ref item; purchase.items) positions[item.id.value] = i;
        report.linesMatch = purchase.items.length == invoice.items.length;
        report.quantitiesMatch = report.linesMatch;
        foreach (ref billed; invoice.items) {
            auto pos = billed.id.value in positions;
            if (!pos) {
                report.linesMatch = false;
                report.quantitiesMatch = false;
                continue;
            }
            auto ordered = purchase.items[*pos];
            if (ordered.productId != billed.productId || ordered.quantity.unit != billed.quantity.unit)
                report.linesMatch = false;
            if (ordered.quantity.amount.raw != billed.quantity.amount.raw)
                report.quantitiesMatch = false;
        }
        if (auto total = invoice.orderId in agreedTotals) {
            report.expectedTotal = *total;
            report.currencyMatches = total.currencyCode == invoice.total.currencyCode;
            report.priceMatches = report.currencyMatches && total.amount.raw == invoice.total.amount.raw;
        }
        return Outcome!InvoiceMatch.ok(report);
    }

    /// A failed check consumes neither key. Callers must serialize writes.
    Outcome!InvoiceMatch recordMatchedInvoice(TenantId tenant, SupplierInvoice invoice,
        ErrorContext context = ErrorContext.init) {
        auto result = matchInvoice(tenant, invoice, context);
        if (result.isErr) return result;
        if (result.value().paymentBlocked) return invoiceError("blocked", context);
        invoiceNumbers[InvoiceKey(invoice.supplierId.value, invoice.id.value)] = true;
        recordedInvoices[invoice.orderId] = invoice;
        return result;
    }

    /// Re-evaluate the stored invoice against current receipts, including reversals.
    Outcome!InvoiceMatch reviewRecordedInvoice(TenantId tenant, PurchaseOrderId orderId,
        ErrorContext context = ErrorContext.init) {
        if (tenant != owner || orderId !in recordedInvoices)
            return invoiceError("unknown", context);
        return evaluateInvoice(recordedInvoices[orderId], context);
    }

    private BillingPart[][PurchaseOrderId] billingPlans;
    private SupplierInvoice[size_t][PurchaseOrderId] installments;
    private SupplierInvoice[InvoiceKey] creditedInvoices;

    private static Outcome!InvoiceBalance billingError(string code, ErrorContext context) {
        ValidationResult result;
        result.addError("inventory.billing." ~ code, "billing", "Invalid billing operation");
        return validatedDomainValue(InvoiceBalance.init, result, context);
    }

    /// Set once for an ordered purchase. Validate the entire plan before mutation.
    Outcome!InvoiceBalance setBillingPlan(TenantId tenant, PurchaseOrderId id, BillingPart[] parts,
        ErrorContext context = ErrorContext.init) {
        if (tenant != owner || id !in agreedTotals || id in billingPlans || id in recordedInvoices ||
            !parts.length || orders[id.value].phase != PurchaseState.ordered)
            return billingError("state", context);
        auto purchase = orders[id.value].purchase;
        auto agreed = agreedTotals[id];
        long left = agreed.amount.raw;
        long[ulong] quantities;
        StockUnit[ulong] units;
        foreach (ref item; purchase.items) {
            quantities[item.id.value] = item.quantity.amount.raw;
            units[item.id.value] = item.quantity.unit;
        }
        foreach (ref part; parts) {
            auto price = part.total.amount.raw;
            if (!part.lines.length || part.total.currencyCode != agreed.currencyCode ||
                price <= 0 || price > left || part.priceTolerance.raw < 0)
                return billingError("price", context);
            left -= price;
            bool[ulong] seen;
            foreach (ref line; part.lines) {
                auto key = line.id.value;
                if (!line.id.isAssigned || key !in quantities || key in seen ||
                    units[key] != line.quantity.unit || line.quantity.amount.raw > quantities[key])
                    return billingError("line", context);
                ValidationResult validation;
                auto quantity = line.quantity;
                quantity.validate(validation, "quantity");
                MeasuredQuantity(quantity.unit, line.tolerance).validate(validation, "tolerance", true);
                if (!validation.isValid) return billingError("quantity", context);
                quantities[key] -= quantity.amount.raw;
                seen[key] = true;
            }
        }
        if (left != 0) return billingError("total", context);
        foreach (remainingQuantity; quantities)
            if (remainingQuantity != 0) return billingError("incomplete", context);
        billingPlans[id] = parts.dup;
        return invoiceBalance(tenant, id, context);
    }

    /// Resolve a specific document. A different active installment cannot clear a credited invoice.
    InvoiceStanding invoiceStanding(TenantId tenant, PurchaseOrderId orderId,
        SupplierInvoiceId number, out SupplierInvoice document) {
        alias S = InvoiceStanding;
        if (tenant != owner || !orderId.isAssigned || !number.isAssigned) return S.unknown;
        if (auto full = orderId in recordedInvoices) {
            if (full.id == number) document = *full;
        }
        if (auto parts = orderId in installments) {
            foreach (ref part; *parts) {
                if (part.id == number) {
                    document = part;
                    break;
                }
            }
        }
        if (!document.id.isAssigned) {
            foreach (ref original; creditedInvoices) {
                if (original.orderId == orderId && original.id == number) {
                    document = original;
                    return S.credited;
                }
            }
            return S.unknown;
        }
        auto balance = invoiceBalance(tenant, orderId);
        return balance.isErr || balance.value().paymentBlocked ? S.blocked : S.payable;
    }

    /// Recompute net billing and receipt coverage from active documents.
    Outcome!InvoiceBalance invoiceBalance(TenantId tenant, PurchaseOrderId id,
        ErrorContext context = ErrorContext.init) {
        if (tenant != owner || id !in agreedTotals)
            return billingError("unknown", context);
        return calculateBalance(id, SupplierInvoice.init, context);
    }

    private Outcome!InvoiceBalance calculateBalance(PurchaseOrderId id, SupplierInvoice candidate,
        ErrorContext context) {
        auto purchase = orders[id.value].purchase;
        auto progress = deliveryProgress(owner, purchase, context);
        if (progress.isErr) return billingError("progress", context);
        long[ulong] available;
        foreach (ref line; progress.value().lines) available[line.line.value] = line.received.amount.raw;
        long net;
        size_t count;
        bool covered = true;
        bool includeInvoice(SupplierInvoice invoice) {
            if (invoice.total.amount.raw > long.max - net) return false;
            net += invoice.total.amount.raw;
            ++count;
            foreach (ref item; invoice.items) {
                auto key = item.id.value;
                if (item.quantity.amount.raw > available[key]) covered = false;
                else available[key] -= item.quantity.amount.raw;
            }
            return true;
        }
        if (auto full = id in recordedInvoices)
            if (!includeInvoice(*full)) return billingError("overflow", context);
        if (auto active = id in installments)
            foreach (ref invoice; *active)
                if (!includeInvoice(invoice)) return billingError("overflow", context);
        if (candidate.id.isAssigned && !includeInvoice(candidate)) return billingError("overflow", context);
        auto agreed = agreedTotals[id];
        auto delta = agreed.amount.raw - net;
        QuoteTotal money(long raw) {
            return QuoteTotal(QuoteTotal.Amount.fromRaw(raw), agreed.currencyCode);
        }
        return Outcome!InvoiceBalance.ok(InvoiceBalance(money(net), money(delta > 0 ? delta : 0),
            money(delta < 0 ? -delta : 0), count, count == 0 || !covered));
    }

    private static bool withinTolerance(long actual, long expected, long tolerance) {
        return (actual > expected ? actual - expected : expected - actual) <= tolerance;
    }

    /// The zero-based part index identifies a fixed allocation, never a caller-supplied limit.
    Outcome!InvoiceBalance recordPartialInvoice(TenantId tenant, size_t index, SupplierInvoice invoice,
        ErrorContext context = ErrorContext.init) {
        auto id = invoice.orderId;
        if (tenant != owner || !validateSnapshot(tenant, invoice).isValid || id !in billingPlans ||
            index >= billingPlans[id].length)
            return billingError("invalid", context);
        auto entry = orders[id.value];
        auto key = InvoiceKey(invoice.supplierId.value, invoice.id.value);
        if ((entry.phase != PurchaseState.ordered && entry.phase != PurchaseState.closed) ||
            entry.purchase.supplierId != invoice.supplierId || key in invoiceNumbers ||
            (id in installments && index in installments[id]))
            return billingError("state", context);
        auto part = billingPlans[id][index];
        if (invoice.items.length != part.lines.length || invoice.total.currencyCode != part.total.currencyCode ||
            !withinTolerance(invoice.total.amount.raw, part.total.amount.raw, part.priceTolerance.raw))
            return billingError("terms", context);
        size_t[ulong] positions;
        foreach (i, ref line; part.lines) positions[line.id.value] = i;
        string[ulong] products;
        foreach (ref item; entry.purchase.items) products[item.id.value] = item.productId.value;
        foreach (ref item; invoice.items) {
            auto pos = item.id.value in positions;
            if (!pos || item.productId.value != products[item.id.value])
                return billingError("product", context);
            auto line = part.lines[*pos];
            if (item.quantity.unit != line.quantity.unit ||
                !withinTolerance(item.quantity.amount.raw, line.quantity.amount.raw, line.tolerance.raw))
                return billingError("quantity", context);
        }
        auto projected = calculateBalance(id, invoice, context);
        if (projected.isErr) return projected;
        if (projected.value().paymentBlocked) return billingError("receipts", context);
        installments[id][index] = invoice;
        invoiceNumbers[key] = true;
        return projected;
    }

    /// Credit an entire active document. Retain the original and both number reservations.
    Outcome!InvoiceBalance creditInvoice(TenantId tenant, PurchaseOrderId id,
        SupplierInvoiceId original, SupplierInvoiceId credit, ErrorContext context = ErrorContext.init) {
        if (tenant != owner || id !in agreedTotals || !original.isAssigned || !credit.isAssigned ||
            !credit.value.length || credit.value != credit.value.strip)
            return billingError("invalid", context);
        auto key = InvoiceKey(orders[id.value].purchase.supplierId.value, credit.value);
        if (key in invoiceNumbers) return billingError("duplicate", context);
        SupplierInvoice source;
        size_t slot;
        bool full = (id in recordedInvoices) !is null;
        if (full) source = recordedInvoices[id];
        else if (auto active = id in installments) {
            foreach (i, ref invoice; *active) {
                if (invoice.id != original) continue;
                source = invoice;
                slot = i;
                break;
            }
        }
        if (source.id != original) return billingError("unknown", context);
        creditedInvoices[key] = source;
        invoiceNumbers[key] = true;
        if (full) recordedInvoices.remove(id);
        else installments[id].remove(slot);
        return invoiceBalance(tenant, id, context);
    }

    private struct ManagedOrder {
        PurchaseOrder purchase;
        PurchaseState phase;
    }
    private ManagedOrder[string] orders;
    private PurchaseMode mode;

    this(TenantId tenant) {
        this(tenant, PurchaseMode.external);
    }

    this(TenantId tenant, PurchaseMode mode) {
        if (mode != PurchaseMode.external && mode != PurchaseMode.managed)
            throw new Exception("Invalid purchase mode");
        this.mode = mode;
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

    /// Only the open part of the specified order allocation can be settled.
    bool findRemaining(TenantId tenant, MaterialDocumentId reservation, OrderReference order,
        out MeasuredQuantity quantity) {
        if (tenant != owner || reservation !in remaining || reservation in reversed ||
            journal[reservation].order != order)
            return false;
        quantity = journal[reservation].quantity;
        quantity.amount = Amount.fromRaw(remaining[reservation]);
        return true;
    }

    Outcome!MaterialDocument settle(TenantId tenant, MaterialDocumentId id,
        MaterialDocumentId reservation, OrderReference order, Movement movement,
        ErrorContext context = ErrorContext.init) {
        MeasuredQuantity open;
        if (!findRemaining(tenant, reservation, order, open))
            return reject("reservation.unavailable", "reservation", context);
        return settlePartial(tenant, id, reservation, order, movement, open, context);
    }

    Outcome!MaterialDocument settlePartial(TenantId tenant, MaterialDocumentId id,
        MaterialDocumentId reservation, OrderReference order, Movement movement,
        MeasuredQuantity quantity, ErrorContext context = ErrorContext.init) {
        MeasuredQuantity open;
        if (!findRemaining(tenant, reservation, order, open) || open.amount.raw == 0 ||
            quantity.unit != open.unit || quantity.amount.raw > open.amount.raw)
            return reject("reservation.unavailable", "reservation", context);
        if (movement != Movement.release && movement != Movement.consume)
            return reject("settlement.invalid", "movement", context);
        return apply(MaterialDocument(owner, id, movement, journal[reservation].stockId,
            quantity, StockBalanceId.init, order, reservation), context);
    }

    private static Outcome!PurchaseState purchaseError(string code, ErrorContext context) {
        ValidationResult result;
        result.addError("inventory.purchase." ~ code, "purchase", "Invalid order or transition");
        return validatedDomainValue(PurchaseState.unset, result, context);
    }

    /// The stored phase remains ordered while net receipts determine fulfillment.
    Outcome!PurchaseState purchaseState(TenantId tenant, PurchaseOrder purchase,
        ErrorContext context = ErrorContext.init) {
        alias S = PurchaseState;
        if (tenant != owner || !validateSnapshot(tenant, purchase).isValid)
            return purchaseError("invalid", context);
        auto entry = purchase.id.value in orders;
        if (!entry || entry.purchase != purchase)
            return purchaseError("unknown", context);
        auto phase = entry.phase;
        if (phase == S.ordered) {
            auto progress = deliveryProgress(tenant, purchase, context);
            if (progress.isErr) return purchaseError("progress", context);
            auto state = progress.value().state;
            if (state == DeliveryState.complete) phase = S.delivered;
            else if (state == DeliveryState.partial) phase = S.partiallyDelivered;
        }
        return Outcome!PurchaseState.ok(phase);
    }

    Outcome!PurchaseState transitionPurchase(TenantId tenant, PurchaseOrder purchase,
        PurchaseAction action, ErrorContext context = ErrorContext.init) {
        PurchaseState current;
        if (action == PurchaseAction.create) {
            if (tenant != owner || !validateSnapshot(tenant, purchase).isValid ||
                purchase.id.value in orders || purchase.id.value in deliveries)
                return purchaseError("invalid", context);
        } else {
            auto prior = purchaseState(tenant, purchase, context);
            if (prior.isErr) return prior;
            current = prior.value();
        }
        auto next = nextPurchaseState(current, action);
        if (next == PurchaseState.unset)
            return purchaseError("transition", context);
        orders[purchase.id.value] = ManagedOrder(purchase, next);
        return Outcome!PurchaseState.ok(next);
    }

    private static Outcome!DeliveryProgress progressError(string code, ErrorContext context) {
        ValidationResult result;
        result.addError("inventory.delivery." ~ code, "purchase", "Invalid or changed purchase order");
        return validatedDomainValue(DeliveryProgress.init, result, context);
    }

    /// Return a detached view in snapshot order. Never sum across units or products.
    Outcome!DeliveryProgress deliveryProgress(TenantId tenant, PurchaseOrder purchase,
        ErrorContext context = ErrorContext.init) {
        if (tenant != owner || !validateSnapshot(tenant, purchase).isValid)
            return progressError("invalid", context);
        if (auto entry = purchase.id.value in orders)
            if (entry.purchase != purchase) return progressError("changed", context);
        if (auto supplier = purchase.id.value in supplierByOrder)
            if (*supplier != purchase.supplierId.value)
                return progressError("changed", context);

        Delivery[ulong] history;
        if (auto existing = purchase.id.value in deliveries)
            history = *existing;
        size_t matched;
        bool anyReceived;
        bool allComplete = true;
        DeliveryProgress report;
        report.lines = new DeliveryLineProgress[purchase.items.length];
        foreach (i, ref item; purchase.items) {
            long received;
            if (auto prior = item.id.value in history) {
                if (!matchesTerms(*prior, item.productId.value, item.quantity))
                    return progressError("changed", context);
                received = prior.received;
                ++matched;
            }
            auto ordered = item.quantity;
            const outstanding = ordered.amount.raw - received;
            auto state = received == 0 ? DeliveryState.open :
                (outstanding == 0 ? DeliveryState.complete : DeliveryState.partial);
            report.lines[i] = DeliveryLineProgress(item.id, ordered,
                MeasuredQuantity(ordered.unit, Amount.fromRaw(received)),
                MeasuredQuantity(ordered.unit, Amount.fromRaw(outstanding)), state);
            anyReceived = anyReceived || received > 0;
            allComplete = allComplete && state == DeliveryState.complete;
        }
        // Snapshot validation guarantees unique line IDs. Do not hide a posted line.
        if (matched != history.length)
            return progressError("changed", context);
        report.state = allComplete ? DeliveryState.complete :
            (anyReceived ? DeliveryState.partial : DeliveryState.open);
        return Outcome!DeliveryProgress.ok(report);
    }

    /// Receive against a trusted order snapshot. Bind the supplier per order and terms per line.
    Outcome!MaterialDocument receiveDelivery(TenantId tenant, MaterialDocumentId id,
        PurchaseOrder purchase, PurchaseOrderLineId line, StockBalanceId stock,
        MeasuredQuantity quantity, ErrorContext context = ErrorContext.init) {
        if (tenant != owner || !validateSnapshot(tenant, purchase).isValid ||
            !line.isAssigned || !stock.isAssigned)
            return reject("delivery.invalid", "purchase", context);
        if (auto entry = purchase.id.value in orders) {
            if (entry.phase != PurchaseState.ordered || entry.purchase != purchase)
                return reject("purchase.state", "purchase", context);
        } else if (mode == PurchaseMode.managed) {
            return reject("purchase.unknown", "purchase", context);
        }
        if (auto supplier = purchase.id.value in supplierByOrder)
            if (*supplier != purchase.supplierId.value)
                return reject("delivery.changed", "purchase", context);
        foreach (ref item; purchase.items) {
            if (item.id != line) continue;
            auto orderId = purchase.id.value;
            auto terms = Delivery(item.productId.value, item.quantity, 0);
            if (auto history = orderId in deliveries) {
                if (auto prior = line.value in *history) {
                    if (!matchesTerms(*prior, terms.product, terms.ordered))
                        return reject("delivery.changed", "purchase", context);
                    terms.received = prior.received;
                }
            }
            if (stock.value.productNumber != terms.product || quantity.unit != terms.ordered.unit ||
                quantity.amount.raw > terms.ordered.amount.raw - terms.received)
                return reject("delivery.mismatch", "quantity", context);
            auto doc = MaterialDocument(owner, id, Movement.receipt, stock, quantity);
            doc.order = OrderReference(orderId);
            doc.purchaseLine = line;
            auto posted = apply(doc, context);
            if (posted.isOk) {
                supplierByOrder[orderId] = purchase.supplierId.value;
                terms.received += quantity.amount.raw;
                deliveries[orderId][line.value] = terms;
            }
            return posted;
        }
        return reject("delivery.unknown", "line", context);
    }

    /// Reverse once against current balances, never by restoring an old snapshot.
    Outcome!MaterialDocument reverse(TenantId tenant, MaterialDocumentId id,
        MaterialDocumentId originalId, ErrorContext context = ErrorContext.init) {
        MaterialDocument doc;
        if (!findDocument(tenant, originalId, doc) || doc.reverses.isAssigned ||
            originalId in reversed ||
            (doc.movement == Movement.reserve && remaining[originalId] != doc.quantity.amount.raw))
            return reject("reversal.unavailable", "reverses", context);
        if (doc.purchaseLine.isAssigned) {
            if (auto entry = doc.order.value in orders)
                if (entry.phase != PurchaseState.ordered)
                    return reject("purchase.state", "reverses", context);
        }
        doc.id = id;
        doc.reverses = originalId;
        return apply(doc, context);
    }

    bool findCount(TenantId tenant, CountId id, out PhysicalCount count) {
        if (tenant != owner || id !in counts) return false;
        count = counts[id];
        return true;
    }

    private Outcome!PhysicalCount countError(string code, ErrorContext context) {
        ValidationResult result;
        result.addError("inventory.count." ~ code, "count", "Invalid inventory count operation");
        return validatedDomainValue(PhysicalCount.init, result, context);
    }

    /// The last successful document identifies the baseline even after a net-zero movement.
    Outcome!PhysicalCount beginCount(TenantId tenant, CountId id, StockBalanceId stock,
        StockUnit unit, ErrorContext context = ErrorContext.init) {
        if (tenant != owner || !id.isAssigned || !id.value.strip.length || id in counts)
            return countError("invalid", context);
        auto book = current(stock, MeasuredQuantity(unit, Amount.init));
        auto validation = validateSnapshot(tenant, book);
        if (book.unit != unit)
            validation.addError("inventory.count.unit", "unit", "Stock unit mismatch");
        auto count = PhysicalCount(id, CountState.open, book);
        if (!validation.isValid)
            return validatedDomainValue(count, validation, context);
        if (stock in latest) count.baseline = latest[stock];
        counts[id] = count;
        return Outcome!PhysicalCount.ok(count);
    }

    /// Recounts may replace an unposted observation. Shortages are recorded
    /// even when reserved stock prevents posting the adjustment.
    Outcome!PhysicalCount recordCount(TenantId tenant, CountId id, MeasuredQuantity actual,
        ErrorContext context = ErrorContext.init) {
        PhysicalCount count;
        if (!findCount(tenant, id, count) ||
            (count.state != CountState.open && count.state != CountState.counted))
            return countError("state", context);
        ValidationResult result;
        actual.validate(result, "counted", true);
        if (actual.unit != count.book.unit ||
            (count.book.id.value.serial.length && actual.amount.raw > 1_000_000))
            result.addError("inventory.count.quantity", "counted", "Unit or serial quantity mismatch");
        if (!result.isValid)
            return validatedDomainValue(count, result, context);
        count.counted = actual.amount;
        count.state = CountState.counted;
        counts[id] = count;
        return Outcome!PhysicalCount.ok(count);
    }

    Outcome!PhysicalCount cancelCount(TenantId tenant, CountId id, ErrorContext context = ErrorContext.init) {
        PhysicalCount count;
        if (!findCount(tenant, id, count) ||
            (count.state != CountState.open && count.state != CountState.counted))
            return countError("state", context);
        count.state = CountState.cancelled;
        counts[id] = count;
        return Outcome!PhysicalCount.ok(count);
    }

    /// Omit the document ID for a matching count. Differences use the normal
    /// receipt/issue checks and remain reversible through the material journal.
    Outcome!PhysicalCount postCount(TenantId tenant, CountId id,
        MaterialDocumentId correction = MaterialDocumentId.init, ErrorContext context = ErrorContext.init) {
        PhysicalCount count;
        if (!findCount(tenant, id, count) || count.state != CountState.counted)
            return countError("state", context);
        auto key = count.book.id;
        if (latest.get(key, MaterialDocumentId.init) != count.baseline)
            return countError("stale", context);
        const delta = count.counted.raw - count.book.onHand.raw;
        if ((delta != 0) != correction.isAssigned)
            return countError("document", context);
        if (delta != 0) {
            auto quantity = MeasuredQuantity(count.book.unit, Amount.fromRaw(delta > 0 ? delta : -delta));
            auto doc = MaterialDocument(owner, correction, delta > 0 ? Movement.receipt : Movement.issue,
                key, quantity);
            doc.countId = id;
            auto posted = apply(doc, context);
            if (posted.isErr) return Outcome!PhysicalCount.err(posted.error());
            count.correction = correction;
        }
        count.state = CountState.posted;
        counts[id] = count;
        return Outcome!PhysicalCount.ok(count);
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
                    source.value.productNumber != target.value.productNumber ||
                    source.value.batch != target.value.batch || source.value.serial != target.value.serial)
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

        SerialKey serialKey;
        if (doc.movement == Movement.receipt && source.isAssigned && source.value.serial.length) {
            serialKey = SerialKey(source.value.productNumber, source.value.serial);
            if (!undo && serialKey in registered)
                return reject("serial.duplicate", "stockId", context);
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
            latest[target] = doc.id;
        }
        balances[source] = changed.value();
        latest[source] = doc.id;
        if (serialKey.serial.length) {
            if (undo) registered.remove(serialKey);
            else registered[serialKey] = true;
        }
        if (undo && doc.purchaseLine.isAssigned)
            deliveries[doc.order.value][doc.purchaseLine.value].received -= doc.quantity.amount.raw;
        if (doc.movement == Movement.reserve && !undo)
            remaining[doc.id] = doc.quantity.amount.raw;
        if (doc.reservation.isAssigned)
            remaining[doc.reservation] += undo ? doc.quantity.amount.raw : -doc.quantity.amount.raw;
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

unittest {
    import uim.domains.inventory : StockKey;
    import uim.domains.measurement : StockUnit;
    alias Id = MaterialDocumentId;
    auto t = TenantId("t");
    auto ledger = new InventoryLedger(t);
    auto stock = StockBalanceId(StockKey("A", "P", "lot1"));
    auto order = OrderReference("001");
    auto full = MeasuredQuantity(StockUnit.kilogram, Amount.fromRaw(900_000));
    auto part = MeasuredQuantity(full.unit, Amount.fromRaw(300_000));
    auto r = Id("reserve");
    assert(ledger.post(t, Id("in"), Movement.receipt, stock, full).isOk);
    assert(ledger.post(t, r, Movement.reserve, stock, full, StockBalanceId.init, order).isOk);
    assert(ledger.settlePartial(t, Id("use"), r, order, Movement.consume, part).isOk);
    assert(ledger.settlePartial(t, Id("over"), r, order, Movement.release, full).isErr);
    assert(ledger.reverse(t, Id("cancel"), r).isErr);
    assert(ledger.settlePartial(t, Id("free"), r, order, Movement.release, part).isOk);
    MeasuredQuantity open;
    assert(!ledger.findRemaining(TenantId("other"), r, order, open));
    assert(ledger.findRemaining(t, r, order, open) && open.amount.raw == 300_000);
    assert(ledger.settle(t, Id("rest"), r, order, Movement.consume).value().quantity.amount.raw == 300_000);
    assert(ledger.findRemaining(t, r, order, open) && open.amount.raw == 0);
    assert(ledger.reverse(t, Id("undo-use"), Id("use")).isOk);
    assert(ledger.findRemaining(t, r, order, open) && open.amount.raw == 300_000);
    assert(ledger.reverse(t, Id("undo-free"), Id("free")).isOk);
    assert(ledger.reverse(t, Id("undo-rest"), Id("rest")).isOk);
    assert(ledger.reverse(t, Id("cancel"), r).isOk);
    MeasuredStock balance;
    assert(ledger.findStock(t, stock, balance) && balance.reserved.raw == 0 &&
        balance.onHand.raw == full.amount.raw);
}

unittest {
    import uim.domains.inventory : StockKey;
    import uim.domains.measurement : StockUnit;
    import uim.domains.procurement : PurchaseOrderId, OrderItem;
    import uim.domains.product : ProductId;
    import uim.domains.businesspartner : BusinessPartnerId;
    alias Id = MaterialDocumentId;
    auto t = TenantId("t");
    auto ledger = new InventoryLedger(t);
    auto line = PurchaseOrderLineId(0);
    auto one = MeasuredQuantity(StockUnit.piece, Amount.fromRaw(1_000_000));
    auto nextLine = PurchaseOrderLineId(1);
    auto items = [OrderItem(line, ProductId("P"), one),
                  OrderItem(nextLine, ProductId("Q"), one)].idup;
    auto order = PurchaseOrder(t, PurchaseOrderId("PO1"), BusinessPartnerId("S"), items);
    auto changed = PurchaseOrder(t, order.id, BusinessPartnerId("T"), items);
    auto p = StockBalanceId(StockKey("A", "P"));
    auto q = StockBalanceId(StockKey("A", "Q"));

    // A rejected first attempt must not bind the supplier.
    assert(ledger.receiveDelivery(t, Id("first"), changed, line, q, one).isErr);
    assert(ledger.receiveDelivery(t, Id("first"), order, line, p, one).isOk);
    auto denied = ledger.receiveDelivery(t, Id("next"), changed, nextLine, q, one);
    assert(denied.isErr && denied.error().issues[0].code == "inventory.delivery.changed");
    MaterialDocument doc;
    MeasuredStock stock;
    assert(!ledger.findDocument(t, Id("next"), doc) && !ledger.findStock(t, q, stock));

    // Reversal reopens quantity but preserves the order's supplier.
    assert(ledger.reverse(t, Id("undo"), Id("first")).isOk);
    assert(ledger.receiveDelivery(t, Id("next"), changed, nextLine, q, one).isErr);
    assert(ledger.receiveDelivery(t, Id("next"), order, nextLine, q, one).isOk);
    auto other = PurchaseOrder(t, PurchaseOrderId("PO2"), changed.supplierId, items);
    assert(ledger.receiveDelivery(t, Id("other"), other, nextLine, q, one).isOk);
}

unittest {
    import uim.domains.inventory : StockKey;
    import uim.domains.measurement : StockUnit;
    import uim.domains.procurement : PurchaseOrderId, OrderItem;
    import uim.domains.product : ProductId;
    import uim.domains.businesspartner : BusinessPartnerId;
    alias Id = MaterialDocumentId;
    auto t = TenantId("t");
    auto ledger = new InventoryLedger(t);
    auto line = PurchaseOrderLineId(0);
    auto one = MeasuredQuantity(StockUnit.piece, Amount.fromRaw(1_000_000));
    auto two = MeasuredQuantity(StockUnit.piece, Amount.fromRaw(2_000_000));
    auto purchase = PurchaseOrder(t, PurchaseOrderId("PO1"), BusinessPartnerId("S"),
        [OrderItem(line, ProductId("P"), two)].idup);
    auto a = StockBalanceId(StockKey("A", "P", "lot1", "001"));
    auto b = StockBalanceId(StockKey("B", "P", "lot1", "001"));
    auto c = StockBalanceId(StockKey("A", "P", "lot2", "002"));
    assert(ledger.receiveDelivery(t, Id("bad"), purchase, line, a, two).isErr);
    assert(ledger.receiveDelivery(t, Id("first"), purchase, line, a, one).isOk);
    assert(ledger.receiveDelivery(t, Id("dup"), purchase, line, b, one).isErr);
    assert(ledger.post(t, Id("wrong"), Movement.transfer, a, one, c).isErr);
    assert(ledger.post(t, Id("move"), Movement.transfer, a, one, b).isOk);
    assert(ledger.receiveDelivery(t, Id("second"), purchase, line, c, one).isOk);
    auto d = StockBalanceId(StockKey("B", "P", "lot3", "003"));
    assert(ledger.receiveDelivery(t, Id("third"), purchase, line, d, one).isErr);
    assert(ledger.reverse(t, Id("undo"), Id("first")).isErr);
    assert(ledger.receiveDelivery(t, Id("third"), purchase, line, d, one).isErr);
    assert(ledger.reverse(t, Id("undo"), Id("second")).isOk);
    assert(ledger.receiveDelivery(t, Id("third"), purchase, line, d, one).isOk);
    assert(ledger.post(t, Id("issue"), Movement.issue, b, one).isOk);
    assert(ledger.post(t, Id("reuse"), Movement.receipt, a, one).isErr);
    assert(ledger.post(t, Id("repeat"), Movement.receipt, c, one).isOk);
    MeasuredStock balance;
    assert(ledger.findStock(t, c, balance) && balance.onHand.raw == one.amount.raw);
}

unittest {
    import uim.domains.inventory : StockKey;
    import uim.domains.measurement : StockUnit;
    auto t = TenantId("t");
    auto ledger = new InventoryLedger(t);
    auto a = StockBalanceId(StockKey("A", "P", "01"));
    auto b = StockBalanceId(StockKey("A", "P", "02"));
    auto q = MeasuredQuantity(StockUnit.liter, Amount.fromRaw(250_000));
    assert(ledger.post(t, MaterialDocumentId("in"), Movement.receipt, a, q).isOk);
    assert(ledger.post(t, MaterialDocumentId("wrong"), Movement.issue, b, q).isErr);
    auto other = StockBalanceId(StockKey("B", "P", "02"));
    assert(ledger.post(t, MaterialDocumentId("move"), Movement.transfer, a, q, other).isErr);
}

unittest {
    import uim.domains.inventory : StockKey;
    alias Doc = MaterialDocumentId;
    auto t = TenantId("t");
    auto ledger = new InventoryLedger(t);
    auto a = StockBalanceId(StockKey("W", "P", "", "", "01", "L1", "A"));
    auto b = StockBalanceId(StockKey("W", "P", "", "", "01", "L1", "B"));
    auto q = MeasuredQuantity(StockUnit.kilogram, Amount.fromRaw(500_000));
    auto zero = MeasuredQuantity(q.unit, Amount.init);
    auto opening = CountId("opening");
    assert(ledger.beginCount(t, opening, a, q.unit).isOk);
    assert(ledger.beginCount(t, opening, a, q.unit).isErr);
    assert(ledger.postCount(t, opening).isErr);
    assert(ledger.recordCount(TenantId("other"), opening, q).isErr);
    assert(ledger.recordCount(t, opening, MeasuredQuantity(StockUnit.gram, q.amount)).isErr);
    assert(ledger.recordCount(t, opening, zero).isOk);
    assert(ledger.recordCount(t, opening, q).isOk);
    assert(ledger.postCount(t, opening).isErr);
    assert(ledger.postCount(t, opening, Doc("gain")).value().state == CountState.posted);
    assert(ledger.postCount(t, opening, Doc("again")).isErr);
    MaterialDocument doc;
    assert(ledger.findDocument(t, Doc("gain"), doc) && doc.countId == opening);
    auto first = CountId("first");
    auto second = CountId("second");
    assert(ledger.beginCount(t, first, a, q.unit).isOk);
    assert(ledger.beginCount(t, second, b, q.unit).isOk);
    assert(ledger.recordCount(t, first, zero).isOk);
    assert(ledger.recordCount(t, second, zero).isOk);
    assert(ledger.post(t, Doc("move"), Movement.transfer, a, q, b).isOk);
    assert(ledger.reverse(t, Doc("undo"), Doc("move")).isOk);
    assert(ledger.postCount(t, first, Doc("loss")).error().issues[0].code == "inventory.count.stale");
    assert(ledger.postCount(t, second).isErr);
    assert(ledger.cancelCount(t, first).isOk && ledger.cancelCount(t, second).isOk);
    assert(ledger.recordCount(t, first, q).isErr);

    auto matched = CountId("matched");
    assert(ledger.beginCount(t, matched, a, q.unit).isOk);
    assert(ledger.recordCount(t, matched, q).isOk);
    assert(ledger.postCount(t, matched).isOk);
    auto loss = CountId("loss");
    assert(ledger.beginCount(t, loss, a, q.unit).isOk);
    assert(ledger.recordCount(t, loss, zero).isOk);
    assert(ledger.postCount(t, loss, Doc("loss")).isOk);
    assert(ledger.findDocument(t, Doc("loss"), doc) && doc.movement == Movement.issue);
    assert(ledger.reverse(t, Doc("restore"), Doc("loss")).isOk);

    assert(ledger.post(t, Doc("hold"), Movement.reserve, a, q,
        StockBalanceId.init, OrderReference("order")).isOk);
    auto blocked = CountId("short");
    assert(ledger.beginCount(t, blocked, a, q.unit).isOk);
    assert(ledger.recordCount(t, blocked, zero).isOk);
    assert(ledger.postCount(t, blocked, Doc("blocked")).isErr);
    assert(!ledger.findDocument(t, Doc("blocked"), doc));
    PhysicalCount count;
    assert(ledger.findCount(t, blocked, count) && count.state == CountState.counted);
    assert(!ledger.findCount(TenantId("other"), blocked, count));
    MeasuredStock stock;
    assert(ledger.findStock(t, a, stock) && stock.onHand.raw == 500_000 && stock.reserved.raw == 500_000);
}

unittest {
    import uim.domains.inventory : StockKey;
    import uim.domains.measurement : StockUnit;
    import uim.domains.procurement : PurchaseOrderId, OrderItem;
    import uim.domains.product : ProductId;
    import uim.domains.businesspartner : BusinessPartnerId;
    alias Id = MaterialDocumentId;
    auto t = TenantId("t");
    auto ledger = new InventoryLedger(t);
    auto line = PurchaseOrderLineId(0);
    auto one = MeasuredQuantity(StockUnit.piece, Amount.fromRaw(1_000_000));
    auto nextLine = PurchaseOrderLineId(1);
    auto half = MeasuredQuantity(StockUnit.kilogram, Amount.fromRaw(500_000));
    auto kg = MeasuredQuantity(StockUnit.kilogram, Amount.fromRaw(1_000_000));
    auto items = [OrderItem(line, ProductId("P"), kg),
                  OrderItem(nextLine, ProductId("Q"), one)].idup;
    auto order = PurchaseOrder(t, PurchaseOrderId("PO"), BusinessPartnerId("S"), items);
    auto p = StockBalanceId(StockKey("A", "P"));
    auto q = StockBalanceId(StockKey("A", "Q"));
    alias State = DeliveryState;
    assert(ledger.deliveryProgress(TenantId("other"), order).isErr);
    assert(ledger.deliveryProgress(t, PurchaseOrder.init).isErr);
    auto initial = ledger.deliveryProgress(t, order).value();
    assert(initial.state == State.open && initial.lines.length == 2);
    assert(initial.lines[0].line == line && initial.lines[0].outstanding == kg);
    assert(ledger.receiveDelivery(t, Id("a"), order, line, p, half).isOk);
    auto first = ledger.deliveryProgress(t, order).value();
    assert(first.state == State.partial && first.lines[0].state == State.partial);
    assert(first.lines[0].received == half && first.lines[0].outstanding == half);
    assert(first.lines[1].state == State.open && first.lines[1].ordered == one);
    auto changed = PurchaseOrder(t, order.id, BusinessPartnerId("T"), items);
    assert(ledger.deliveryProgress(t, changed).isErr);
    auto missing = PurchaseOrder(t, order.id, order.supplierId, items[1 .. $]);
    assert(ledger.deliveryProgress(t, missing).isErr);
    auto altered = PurchaseOrder(t, order.id, order.supplierId,
        [OrderItem(line, ProductId("P"), half), OrderItem(nextLine, ProductId("Q"), one)].idup);
    assert(ledger.deliveryProgress(t, altered).isErr);
    assert(ledger.receiveDelivery(t, Id("b"), order, line, p, half).isOk);
    auto mixed = ledger.deliveryProgress(t, order).value();
    assert(mixed.state == State.partial && mixed.lines[0].state == State.complete);
    assert(mixed.lines[0].outstanding.amount.raw == 0);
    assert(ledger.receiveDelivery(t, Id("c"), order, nextLine, q, one).isOk);
    assert(ledger.deliveryProgress(t, order).value().state == State.complete);
    assert(ledger.reverse(t, Id("undo-b"), Id("b")).isOk);
    assert(ledger.deliveryProgress(t, order).value().state == State.partial);
    assert(ledger.reverse(t, Id("undo-c"), Id("c")).isOk);
    assert(ledger.reverse(t, Id("undo-a"), Id("a")).isOk);
    assert(ledger.deliveryProgress(t, order).value().state == State.open);
    assert(ledger.deliveryProgress(t, missing).isErr);
    assert(first.lines[0].received == half);
}

unittest {
    import uim.domains.inventory : StockKey;
    import uim.domains.measurement : StockUnit;
    import uim.domains.procurement : PurchaseOrderId, OrderItem;
    import uim.domains.product : ProductId;
    import uim.domains.businesspartner : BusinessPartnerId;
    alias Id = MaterialDocumentId;
    auto t = TenantId("t");
    auto ledger = new InventoryLedger(t, PurchaseMode.managed);
    auto line = PurchaseOrderLineId(0);
    auto one = MeasuredQuantity(StockUnit.piece, Amount.fromRaw(1_000_000));
    auto nextLine = PurchaseOrderLineId(1);
    auto kg = MeasuredQuantity(StockUnit.kilogram, Amount.fromRaw(1_000_000));
    auto items = [OrderItem(line, ProductId("P"), kg),
                  OrderItem(nextLine, ProductId("Q"), one)].idup;
    auto order = PurchaseOrder(t, PurchaseOrderId("PO"), BusinessPartnerId("S"), items);
    auto p = StockBalanceId(StockKey("A", "P"));
    auto q = StockBalanceId(StockKey("A", "Q"));
    alias S = PurchaseState;
    alias A = PurchaseAction;
    auto foreign = TenantId("other");
    assert(ledger.receiveDelivery(t, Id("a"), order, line, p, kg).isErr);
    assert(ledger.transitionPurchase(foreign, order, A.create).isErr);
    assert(ledger.transitionPurchase(t, order, A.create).value() == S.draft);
    assert(ledger.transitionPurchase(t, order, A.create).isErr);
    assert(ledger.transitionPurchase(t, order, A.place).isErr);
    assert(ledger.transitionPurchase(t, order, A.approve).value() == S.approved);
    assert(ledger.receiveDelivery(t, Id("a"), order, line, p, kg).isErr);
    assert(ledger.transitionPurchase(foreign, order, A.place).isErr);
    assert(ledger.transitionPurchase(t, order, A.place).value() == S.ordered);
    auto shortened = PurchaseOrder(t, order.id, order.supplierId, items[0 .. 1]);
    assert(ledger.receiveDelivery(t, Id("a"), shortened, line, p, kg).isErr);
    assert(ledger.deliveryProgress(t, shortened).isErr);
    assert(ledger.transitionPurchase(t, shortened, A.cancel).isErr);
    assert(ledger.receiveDelivery(t, Id("a"), order, line, p, kg).isOk);
    assert(ledger.purchaseState(t, order).value() == S.partiallyDelivered);
    assert(ledger.transitionPurchase(t, order, A.cancel).isErr);
    assert(ledger.transitionPurchase(t, order, A.close).isErr);
    assert(ledger.receiveDelivery(t, Id("b"), order, nextLine, q, one).isOk);
    assert(ledger.purchaseState(t, order).value() == S.delivered);
    assert(ledger.reverse(t, Id("undo"), Id("a")).isOk);
    assert(ledger.purchaseState(t, order).value() == S.partiallyDelivered);
    assert(ledger.receiveDelivery(t, Id("c"), order, line, p, kg).isOk);
    assert(ledger.transitionPurchase(t, order, A.close).value() == S.closed);
    assert(ledger.reverse(t, Id("blocked"), Id("c")).isErr);
    assert(ledger.deliveryProgress(t, order).value().state == DeliveryState.complete);
    assert(ledger.transitionPurchase(t, order, A.cancel).isErr);

    auto other = new InventoryLedger(t);
    foreach (action; [A.create, A.approve, A.place])
        assert(other.transitionPurchase(t, order, action).isOk);
    assert(other.receiveDelivery(t, Id("d"), order, line, p, kg).isOk);
    assert(other.reverse(t, Id("e"), Id("d")).isOk);
    assert(other.purchaseState(t, order).value() == S.ordered);
    assert(other.transitionPurchase(t, order, A.cancel).value() == S.cancelled);
    assert(other.receiveDelivery(t, Id("f"), order, line, p, kg).isErr);
    assert(other.transitionPurchase(t, order, A.create).isErr);
    auto legacy = new InventoryLedger(t);
    assert(legacy.receiveDelivery(t, Id("g"), order, line, p, kg).isOk);
    assert(legacy.transitionPurchase(t, order, A.create).isErr);
}

unittest {
    import uim.domains.inventory : StockKey;
    import uim.domains.measurement : StockUnit;
    import uim.domains.procurement : PurchaseOrderId, OrderItem;
    import uim.domains.product : ProductId;
    import uim.domains.businesspartner : BusinessPartnerId;
    alias Id = MaterialDocumentId;
    auto t = TenantId("t");
    auto ledger = new InventoryLedger(t, PurchaseMode.managed);
    auto line = PurchaseOrderLineId(0);
    auto one = MeasuredQuantity(StockUnit.piece, Amount.fromRaw(1_000_000));
    auto nextLine = PurchaseOrderLineId(1);
    auto kg = MeasuredQuantity(StockUnit.kilogram, Amount.fromRaw(1_000_000));
    auto items = [OrderItem(line, ProductId("P"), kg),
                  OrderItem(nextLine, ProductId("Q"), one)].idup;
    import uim.domains.domain.types.ids.user : toUserId;
    alias State = RequisitionState;
    alias Decision = RequisitionDecision;
    auto requester = toUserId("requester");
    auto reviewer = toUserId("reviewer");
    auto id = RequisitionId("R1");
    auto request = PurchaseRequisition(t, id, requester, items);
    auto foreign = TenantId("other");
    auto supplier = BusinessPartnerId("S");
    auto po = PurchaseOrderId("PO");
    assert(ledger.submitRequisition(foreign, request, requester).isErr);
    assert(ledger.submitRequisition(t, request, reviewer).isErr);
    assert(ledger.submitRequisition(t, PurchaseRequisition(t, id, requester, null), requester).isErr);
    auto duplicates = [OrderItem(line, ProductId("P"), kg), OrderItem(line, ProductId("Q"), one)].idup;
    assert(ledger.submitRequisition(t, PurchaseRequisition(t, id, requester, duplicates), requester).isErr);
    assert(ledger.submitRequisition(t, request, requester).value().state == State.submitted);
    assert(ledger.submitRequisition(t, request, requester).isErr);
    assert(ledger.convertRequisition(t, id, po, supplier).isErr);
    assert(ledger.decideRequisition(foreign, id, reviewer, Decision.approve).isErr);
    assert(ledger.decideRequisition(t, id, requester, Decision.approve).isErr);
    assert(ledger.decideRequisition(t, id, UserId.init, Decision.approve).isErr);
    assert(ledger.decideRequisition(t, id, reviewer, Decision.unset).isErr);
    assert(ledger.decideRequisition(t, id, reviewer, Decision.approve).value().state == State.approved);
    assert(ledger.decideRequisition(t, id, reviewer, Decision.reject).isErr);
    assert(ledger.convertRequisition(foreign, id, po, supplier).isErr);
    assert(ledger.convertRequisition(t, id, po, BusinessPartnerId.init).isErr);
    auto taken = PurchaseOrder(t, PurchaseOrderId("taken"), supplier, items);
    assert(ledger.transitionPurchase(t, taken, PurchaseAction.create).isOk);
    assert(ledger.convertRequisition(t, id, taken.id, supplier).isErr);
    auto order = ledger.convertRequisition(t, id, po, supplier).value();
    assert(order.items == items && order.id == po && order.supplierId == supplier);
    assert(ledger.purchaseState(t, order).value() == PurchaseState.draft);
    assert(ledger.receiveDelivery(t, Id("early"), order, line, StockBalanceId(StockKey("A", "P")), kg).isErr);
    assert(ledger.convertRequisition(t, id, PurchaseOrderId("again"), supplier).isErr);
    RequisitionRecord record;
    assert(ledger.findRequisition(t, id, record) && record.state == State.converted);
    assert(record.orderId == po && record.reviewer == reviewer);
    assert(!ledger.findRequisition(foreign, id, record) && record.state == State.unset);
    request.id = RequisitionId("R2");
    assert(ledger.submitRequisition(t, request, requester).isOk);
    assert(ledger.decideRequisition(t, request.id, reviewer, Decision.reject).value().state == State.rejected);
    assert(ledger.decideRequisition(t, request.id, reviewer, Decision.approve).isErr);
    assert(ledger.convertRequisition(t, request.id, PurchaseOrderId("new"), supplier).isErr);
}

unittest {
    import uim.domains.measurement : StockUnit;
    import uim.domains.procurement : PurchaseOrderId, OrderItem;
    import uim.domains.product : ProductId;
    import uim.domains.businesspartner : BusinessPartnerId;
    auto t = TenantId("t");
    auto ledger = new InventoryLedger(t, PurchaseMode.managed);
    auto line = PurchaseOrderLineId(0);
    auto one = MeasuredQuantity(StockUnit.piece, Amount.fromRaw(1_000_000));
    auto nextLine = PurchaseOrderLineId(1);
    auto kg = MeasuredQuantity(StockUnit.kilogram, Amount.fromRaw(1_000_000));
    auto items = [OrderItem(line, ProductId("P"), kg),
                  OrderItem(nextLine, ProductId("Q"), one)].idup;
    import uim.domains.domain.types.ids.user : toUserId;
    alias Decision = RequisitionDecision;
    auto requester = toUserId("requester");
    auto reviewer = toUserId("reviewer");
    auto id = RequisitionId("R1");
    auto request = PurchaseRequisition(t, id, requester, items);
    auto foreign = TenantId("other");
    auto supplier = BusinessPartnerId("S");
    auto po = PurchaseOrderId("PO");
    import uim.domains.procurement : QuoteTotal;
    alias Price = QuoteTotal.Amount;
    auto buyer = toUserId("buyer");
    auto first = SupplierQuote(t, QuoteId("A"), id, supplier, items,
        QuoteTotal(Price.fromRaw(10_000_001), "EUR"));
    auto lower = SupplierQuote(t, QuoteId("B"), id, BusinessPartnerId("B"), items,
        QuoteTotal(Price.fromRaw(10_000_000), "EUR"));
    assert(ledger.submitRequisition(t, request, requester).isOk);
    assert(ledger.submitQuote(t, first).isErr);
    assert(ledger.decideRequisition(t, id, reviewer, Decision.approve).isOk);
    assert(ledger.submitQuote(foreign, first).isErr);
    auto bad = first;
    bad.tenantId = foreign;
    assert(ledger.submitQuote(t, bad).isErr);
    bad = first;
    bad.items = items[0 .. 1];
    assert(ledger.submitQuote(t, bad).isErr);
    bad = first;
    bad.total = QuoteTotal(Price.fromRaw(0), "EUR");
    assert(ledger.submitQuote(t, bad).isErr);
    assert(ledger.submitQuote(t, first).isOk);
    bad = lower;
    bad.total = QuoteTotal(Price.fromRaw(1), "USD");
    assert(ledger.submitQuote(t, bad).isErr);
    bad = lower;
    bad.id = first.id;
    assert(ledger.submitQuote(t, bad).isErr);
    bad = lower;
    bad.supplierId = supplier;
    assert(ledger.submitQuote(t, bad).isErr);
    assert(ledger.submitQuote(t, lower).isOk);
    auto tied = lower;
    tied.id = QuoteId("C");
    tied.supplierId = BusinessPartnerId("C");
    assert(ledger.submitQuote(t, tied).isOk);
    auto ranked = ledger.compareQuotes(t, id);
    assert(ranked.length == 3 && ranked[0].id == lower.id &&
        ranked[1].id == tied.id && ranked[2].id == first.id);
    ranked[0] = first;
    assert(ledger.compareQuotes(t, id)[0].id == lower.id);
    assert(!ledger.compareQuotes(foreign, id).length);
    assert(ledger.convertRequisition(t, id, po, supplier).isErr);
    assert(ledger.selectQuote(foreign, id, lower.id, buyer).isErr);
    assert(ledger.selectQuote(t, id, lower.id, UserId.init).isErr);
    assert(ledger.selectQuote(t, id, QuoteId("missing"), buyer).isErr);
    assert(ledger.selectQuote(t, id, first.id, buyer, "  ").isErr);
    assert(ledger.selectQuote(t, id, first.id, buyer, "Earlier delivery").isOk);
    assert(ledger.selectQuote(t, id, lower.id, buyer).isErr);
    assert(ledger.submitQuote(t, first).isErr);
    assert(ledger.convertRequisition(t, id, po, lower.supplierId).isErr);
    auto draft = ledger.convertRequisition(t, id, po, supplier).value();
    assert(draft.supplierId == supplier && ledger.purchaseState(t, draft).value() == PurchaseState.draft);
    QuoteSelection selection;
    assert(ledger.findSelection(t, id, selection) && selection.buyer == buyer &&
        selection.reason == "Earlier delivery" && selection.quote.id == first.id);
    assert(!ledger.findSelection(foreign, id, selection) && !selection.quote.id.isAssigned);
    request.id = RequisitionId("R2");
    assert(ledger.submitRequisition(t, request, requester).isOk);
    assert(ledger.decideRequisition(t, request.id, reviewer, Decision.approve).isOk);
    lower.requisitionId = request.id;
    tied.requisitionId = request.id;
    assert(ledger.submitQuote(t, lower).isOk && ledger.submitQuote(t, tied).isOk);
    assert(ledger.selectQuote(t, request.id, tied.id, buyer).isOk);
}

unittest {
    import uim.domains.measurement : StockUnit;
    import uim.domains.procurement : PurchaseOrderId, OrderItem;
    import uim.domains.product : ProductId;
    import uim.domains.businesspartner : BusinessPartnerId;
    auto t = TenantId("t");
    auto ledger = new InventoryLedger(t, PurchaseMode.managed);
    auto line = PurchaseOrderLineId(0);
    auto one = MeasuredQuantity(StockUnit.piece, Amount.fromRaw(1_000_000));
    auto nextLine = PurchaseOrderLineId(1);
    auto kg = MeasuredQuantity(StockUnit.kilogram, Amount.fromRaw(1_000_000));
    auto items = [OrderItem(line, ProductId("P"), kg),
                  OrderItem(nextLine, ProductId("Q"), one)].idup;
    import uim.domains.domain.types.ids.user : toUserId;
    alias Decision = RequisitionDecision;
    auto requester = toUserId("requester");
    auto reviewer = toUserId("reviewer");
    auto id = RequisitionId("R1");
    auto request = PurchaseRequisition(t, id, requester, items);
    auto foreign = TenantId("other");
    auto supplier = BusinessPartnerId("S");
    auto po = PurchaseOrderId("PO");
    import uim.domains.procurement : QuoteTotal;
    alias Price = QuoteTotal.Amount;
    auto buyer = toUserId("buyer");
    auto first = SupplierQuote(t, QuoteId("A"), id, supplier, items,
        QuoteTotal(Price.fromRaw(10_000_001), "EUR"));
    import uim.domains.inventory : StockKey;
    import uim.domains.procurement : SupplierInvoiceId;
    alias Doc = MaterialDocumentId;
    assert(InvoiceMatch.init.paymentBlocked);
    assert(ledger.submitRequisition(t, request, requester).isOk);
    assert(ledger.decideRequisition(t, id, reviewer, Decision.approve).isOk);
    assert(ledger.submitQuote(t, first).isOk);
    assert(ledger.selectQuote(t, id, first.id, buyer).isOk);
    auto order = ledger.convertRequisition(t, id, po, supplier).value();
    auto invoice = SupplierInvoice(t, SupplierInvoiceId("INV"), po, supplier,
        [OrderItem(nextLine, ProductId("Q"), one), OrderItem(line, ProductId("P"), kg)].idup,
        first.total);
    assert(ledger.matchInvoice(foreign, invoice).isErr);
    assert(!ledger.matchInvoice(t, invoice).value().orderEligible);
    assert(ledger.transitionPurchase(t, order, PurchaseAction.approve).isOk);
    assert(ledger.transitionPurchase(t, order, PurchaseAction.place).isOk);
    auto p = StockBalanceId(StockKey("A", "P"));
    auto q = StockBalanceId(StockKey("A", "Q"));
    assert(ledger.receiveDelivery(t, Doc("p"), order, line, p, kg).isOk);
    assert(!ledger.matchInvoice(t, invoice).value().fullyReceived);
    assert(ledger.recordMatchedInvoice(t, invoice).isErr);
    assert(ledger.receiveDelivery(t, Doc("q"), order, nextLine, q, one).isOk);
    auto bad = invoice;
    bad.tenantId = foreign;
    assert(ledger.matchInvoice(t, bad).isErr);
    bad = invoice;
    bad.supplierId = BusinessPartnerId("different");
    assert(!ledger.matchInvoice(t, bad).value().supplierMatches);
    bad = invoice;
    bad.items = items[0 .. 1];
    assert(!ledger.matchInvoice(t, bad).value().linesMatch);
    auto less = MeasuredQuantity(kg.unit, Amount.fromRaw(999_999));
    bad.items = [OrderItem(line, ProductId("P"), less), OrderItem(nextLine, ProductId("Q"), one)].idup;
    assert(!ledger.matchInvoice(t, bad).value().quantitiesMatch);
    assert(ledger.recordMatchedInvoice(t, bad).isErr);
    bad = invoice;
    bad.total = QuoteTotal(first.total.amount, "USD");
    assert(!ledger.matchInvoice(t, bad).value().currencyMatches);
    bad.total = QuoteTotal(Price.fromRaw(10_000_002), "EUR");
    assert(!ledger.matchInvoice(t, bad).value().priceMatches);
    assert(ledger.recordMatchedInvoice(t, bad).isErr);
    assert(!ledger.recordMatchedInvoice(t, invoice).value().paymentBlocked);
    assert(ledger.recordMatchedInvoice(t, invoice).isErr);
    bad = invoice;
    bad.id = SupplierInvoiceId("another");
    assert(ledger.matchInvoice(t, bad).value().duplicate);
    assert(ledger.reviewRecordedInvoice(foreign, po).isErr);
    assert(ledger.reverse(t, Doc("undo"), Doc("q")).isOk);
    assert(ledger.reviewRecordedInvoice(t, po).value().paymentBlocked);
    assert(ledger.receiveDelivery(t, Doc("again"), order, nextLine, q, one).isOk);
    assert(ledger.transitionPurchase(t, order, PurchaseAction.close).isOk);
    assert(!ledger.reviewRecordedInvoice(t, po).value().paymentBlocked);
    SupplierInvoice resolved;
    assert(ledger.invoiceStanding(t, po, invoice.id, resolved) == InvoiceStanding.payable);
    auto credit = ledger.creditInvoice(t, po, invoice.id, SupplierInvoiceId("CN")).value();
    assert(ledger.invoiceStanding(t, po, invoice.id, resolved) == InvoiceStanding.credited);
    assert(credit.activeInvoices == 0 && credit.outstanding.amount.raw == first.total.amount.raw);
    assert(ledger.reviewRecordedInvoice(t, po).isErr);

    auto direct = PurchaseOrder(t, PurchaseOrderId("direct"), supplier, items);
    foreach (action; [PurchaseAction.create, PurchaseAction.approve, PurchaseAction.place])
        assert(ledger.transitionPurchase(t, direct, action).isOk);
    assert(ledger.receiveDelivery(t, Doc("p2"), direct, line, p, kg).isOk);
    assert(ledger.receiveDelivery(t, Doc("q2"), direct, nextLine, q, one).isOk);
    invoice.orderId = direct.id;
    assert(ledger.matchInvoice(t, invoice).value().duplicate);
    invoice.id = SupplierInvoiceId("direct");
    auto missing = ledger.matchInvoice(t, invoice).value();
    assert(!missing.duplicate && missing.fullyReceived && !missing.expectedTotal.isValid && missing.paymentBlocked);
}

unittest {
    import uim.domains.measurement : StockUnit;
    import uim.domains.procurement : PurchaseOrderId, OrderItem;
    import uim.domains.product : ProductId;
    import uim.domains.businesspartner : BusinessPartnerId;
    auto t = TenantId("t");
    auto ledger = new InventoryLedger(t, PurchaseMode.managed);
    auto line = PurchaseOrderLineId(0);
    auto one = MeasuredQuantity(StockUnit.piece, Amount.fromRaw(1_000_000));
    auto nextLine = PurchaseOrderLineId(1);
    auto kg = MeasuredQuantity(StockUnit.kilogram, Amount.fromRaw(1_000_000));
    auto items = [OrderItem(line, ProductId("P"), kg),
                  OrderItem(nextLine, ProductId("Q"), one)].idup;
    import uim.domains.domain.types.ids.user : toUserId;
    alias Decision = RequisitionDecision;
    auto requester = toUserId("requester");
    auto reviewer = toUserId("reviewer");
    auto id = RequisitionId("R1");
    auto request = PurchaseRequisition(t, id, requester, items);
    auto foreign = TenantId("other");
    auto supplier = BusinessPartnerId("S");
    auto po = PurchaseOrderId("PO");
    import uim.domains.procurement : QuoteTotal;
    alias Price = QuoteTotal.Amount;
    auto buyer = toUserId("buyer");
    auto first = SupplierQuote(t, QuoteId("A"), id, supplier, items,
        QuoteTotal(Price.fromRaw(10_000_001), "EUR"));
    import uim.domains.inventory : StockKey;
    import uim.domains.procurement : SupplierInvoiceId;
    alias Doc = MaterialDocumentId;
    assert(InvoiceMatch.init.paymentBlocked);
    assert(ledger.submitRequisition(t, request, requester).isOk);
    assert(ledger.decideRequisition(t, id, reviewer, Decision.approve).isOk);
    assert(ledger.submitQuote(t, first).isOk);
    assert(ledger.selectQuote(t, id, first.id, buyer).isOk);
    auto order = ledger.convertRequisition(t, id, po, supplier).value();
    auto invoice = SupplierInvoice(t, SupplierInvoiceId("INV"), po, supplier,
        [OrderItem(nextLine, ProductId("Q"), one), OrderItem(line, ProductId("P"), kg)].idup,
        first.total);
    assert(ledger.matchInvoice(foreign, invoice).isErr);
    assert(!ledger.matchInvoice(t, invoice).value().orderEligible);
    assert(ledger.transitionPurchase(t, order, PurchaseAction.approve).isOk);
    assert(ledger.transitionPurchase(t, order, PurchaseAction.place).isOk);
    alias Number = SupplierInvoiceId;
    auto half = MeasuredQuantity(kg.unit, Amount.fromRaw(500_000));
    auto a = BillingPart([BillingLine(line, half, Amount.fromRaw(1))].idup,
        QuoteTotal(Price.fromRaw(4_000_000), "EUR"), Price.fromRaw(2));
    auto b = BillingPart([BillingLine(line, half), BillingLine(nextLine, one)].idup,
        QuoteTotal(Price.fromRaw(6_000_001), "EUR"));
    assert(ledger.setBillingPlan(foreign, po, [a,b]).isErr);
    assert(ledger.setBillingPlan(t, po, [a]).isErr);
    auto invalid = b;
    invalid.lines = [BillingLine(nextLine, one)].idup;
    assert(ledger.setBillingPlan(t, po, [a,invalid]).isErr);
    auto plan = [a,b];
    assert(ledger.setBillingPlan(t, po, plan).value().outstanding.amount.raw == 10_000_001);
    plan[0] = b;
    assert(ledger.setBillingPlan(t, po, [a,b]).isErr);
    auto p = StockBalanceId(StockKey("A", "P"));
    auto q = StockBalanceId(StockKey("A", "Q"));
    auto part = SupplierInvoice(t, Number("1"), po, supplier,
        [OrderItem(line, ProductId("P"), half)].idup, a.total);
    assert(ledger.recordPartialInvoice(t, 0, part).isErr);
    assert(ledger.receiveDelivery(t, Doc("p"), order, line, p, half).isOk);
    assert(ledger.recordPartialInvoice(foreign, 0, part).isErr);
    auto bad = part;
    bad.total = QuoteTotal(Price.fromRaw(4_000_003), "EUR");
    assert(ledger.recordPartialInvoice(t, 0, bad).isErr);
    bad.total = QuoteTotal(Price.fromRaw(4_000_000), "USD");
    assert(ledger.recordPartialInvoice(t, 0, bad).isErr);
    bad = part;
    bad.items = [OrderItem(line, ProductId("P"), MeasuredQuantity(kg.unit, Amount.fromRaw(499_998)))].idup;
    assert(ledger.recordPartialInvoice(t, 0, bad).isErr);
    bad.items = [OrderItem(line, ProductId("P"), MeasuredQuantity(kg.unit, Amount.fromRaw(500_001)))].idup;
    assert(ledger.recordPartialInvoice(t, 0, bad).isErr);
    part.items = [OrderItem(line, ProductId("P"), MeasuredQuantity(kg.unit, Amount.fromRaw(499_999)))].idup;
    part.total = QuoteTotal(Price.fromRaw(4_000_002), "EUR");
    auto balance = ledger.recordPartialInvoice(t, 0, part).value();
    assert(balance.activeInvoices == 1 && balance.outstanding.amount.raw == 5_999_999);
    assert(ledger.recordPartialInvoice(t, 0, part).isErr);
    assert(ledger.reverse(t, Doc("undo"), Doc("p")).isOk);
    assert(ledger.invoiceBalance(t, po).value().paymentBlocked);
    SupplierInvoice resolved;
    assert(ledger.invoiceStanding(t, po, part.id, resolved) == InvoiceStanding.blocked);
    assert(ledger.invoiceStanding(foreign, po, part.id, resolved) == InvoiceStanding.unknown);
    assert(!resolved.id.isAssigned);
    assert(ledger.receiveDelivery(t, Doc("again"), order, line, p, kg).isOk);
    assert(ledger.receiveDelivery(t, Doc("q"), order, nextLine, q, one).isOk);
    assert(ledger.recordMatchedInvoice(t, invoice).isErr);
    auto second = SupplierInvoice(t, Number("2"), po, supplier,
        [OrderItem(nextLine, ProductId("Q"), one), OrderItem(line, ProductId("P"), half)].idup, b.total);
    auto complete = ledger.recordPartialInvoice(t, 1, second).value();
    assert(!complete.paymentBlocked && complete.excess.amount.raw == 2 && complete.outstanding.amount.raw == 0);
    assert(ledger.creditInvoice(foreign, po, part.id, Number("C")).isErr);
    assert(ledger.creditInvoice(t, po, part.id, second.id).isErr);
    auto credited = ledger.creditInvoice(t, po, part.id, Number("C")).value();
    assert(ledger.invoiceStanding(t, po, part.id, resolved) == InvoiceStanding.credited);
    assert(ledger.invoiceStanding(t, po, second.id, resolved) == InvoiceStanding.payable);
    assert(credited.activeInvoices == 1 && credited.outstanding.amount.raw == 4_000_000);
    assert(ledger.creditInvoice(t, po, part.id, Number("D")).isErr);
    assert(ledger.recordPartialInvoice(t, 0, part).isErr);
    part.id = Number("C");
    assert(ledger.recordPartialInvoice(t, 0, part).isErr);
    part.id = Number("3");
    part.total = a.total;
    assert(ledger.recordPartialInvoice(t, 0, part).value().netInvoiced.amount.raw == 10_000_001);
    assert(ledger.invoiceBalance(foreign, po).isErr);
}
