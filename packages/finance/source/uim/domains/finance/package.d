// SPDX-License-Identifier: Apache-2.0
module uim.domains.finance;

import core.time : dur;
import std.datetime.date : Date;
import std.string : strip;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.domains.domain.validation : validatedDomainValue;
import uim.domains.businesspartner : BusinessPartnerId;
import uim.domains.procurement : SupplierInvoice, InvoiceStanding, PurchaseOrderId,
    SupplierInvoiceId, QuoteTotal;
import uim.foundation.core.errors : Outcome, ErrorContext;
import uim.foundation.core.validation : ValidationResult;

@safe:

alias InvoiceLookup = InvoiceStanding delegate(TenantId, PurchaseOrderId,
    SupplierInvoiceId, out SupplierInvoice) @safe;

struct PaymentTerms {
    ushort netDays;
    ushort discountDays;
    ushort discountBasisPoints;
    ubyte decimals = 6;

    bool valid() const {
        return discountDays <= netDays && discountBasisPoints < 10_000 &&
            (discountBasisPoints != 0 || discountDays == 0) && decimals <= 6;
    }
}

struct PayableKey {
    BusinessPartnerId supplier;
    SupplierInvoiceId invoice;
}

enum PayableState { unknown, blocked, open, overdue, credited, settled }

struct Payable {
    PayableKey key;
    PurchaseOrderId orderId;
    Date baseline;
    Date due;
    Date discountThrough;
    QuoteTotal gross;
    QuoteTotal discount;
    QuoteTotal payable;
    PayableState state;
    QuoteTotal paid;
    string settlementId;
    Date settledOn;

    bool canSettle() const {
        return state == PayableState.open || state == PayableState.overdue;
    }
}

/// One tenant per book. The caller serializes changes with the invoice source.
final class PayablesLedger {
    private TenantId owner;
    private InvoiceLookup lookup;
    private struct Entry {
        Payable item;
        PaymentTerms terms;
    }
    private Entry[PayableKey] entries;
    private PayableKey[] sequence;
    private bool[string] settlements;

    this(TenantId tenant, InvoiceLookup source) {
        if (!tenant.isAssigned || !tenant.value.strip.length || source is null)
            throw new Exception("Tenant and invoice lookup required");
        owner = tenant;
        lookup = source;
    }

    private static Outcome!Payable reject(string code, ErrorContext context) {
        ValidationResult result;
        result.addError("finance.payable." ~ code, "payable", "Invalid payable operation");
        return validatedDomainValue(Payable.init, result, context);
    }

    private static long quantum(PaymentTerms terms) {
        long unit = 1;
        foreach (i; terms.decimals .. 6) unit *= 10;
        return unit;
    }

    // Round half up in caller-specified minor units without gross * rate overflow.
    private static long discountRaw(long gross, PaymentTerms terms) {
        auto unit = quantum(terms);
        auto count = gross / unit;
        long rate = terms.discountBasisPoints;
        return ((count / 10_000) * rate +
            ((count % 10_000) * rate + 5_000) / 10_000) * unit;
    }

    private static QuoteTotal amount(QuoteTotal gross, long raw) {
        return QuoteTotal(QuoteTotal.Amount.fromRaw(raw), gross.currencyCode);
    }

    Outcome!Payable post(TenantId tenant, PurchaseOrderId order, PayableKey key,
        Date baseline, PaymentTerms terms, ErrorContext context = ErrorContext.init) {
        if (tenant != owner || !order.isAssigned || !key.supplier.isAssigned ||
            !key.invoice.isAssigned || key in entries || !terms.valid ||
            baseline == Date.init || baseline.year < 1 || baseline.year > 9999)
            return reject("invalid", context);
        SupplierInvoice invoice;
        auto standing = lookup(owner, order, key.invoice, invoice);
        if ((standing != InvoiceStanding.payable && standing != InvoiceStanding.blocked) ||
            invoice.tenantId != owner || invoice.orderId != order || invoice.id != key.invoice ||
            invoice.supplierId != key.supplier || !invoice.total.isValid || invoice.total.amount.raw <= 0 ||
            invoice.total.amount.raw % quantum(terms) != 0)
            return reject("source", context);
        if (discountRaw(invoice.total.amount.raw, terms) >= invoice.total.amount.raw)
            return reject("discount", context);
        auto due = baseline + dur!"days"(terms.netDays);
        if (due.year > 9999) return reject("date", context);
        auto item = Payable(key, order, baseline, due, baseline + dur!"days"(terms.discountDays), invoice.total);
        auto entry = Entry(item, terms);
        entries[key] = entry;
        sequence ~= key;
        return Outcome!Payable.ok(assess(entry, baseline, standing));
    }

    private static Payable assess(Entry entry, Date on, InvoiceStanding standing) {
        auto item = entry.item;
        auto gross = item.gross.amount.raw;
        long discount;
        if (standing == InvoiceStanding.credited) item.state = PayableState.credited;
        else if (standing != InvoiceStanding.payable || on < item.baseline)
            item.state = PayableState.blocked;
        else {
            item.state = on > item.due ? PayableState.overdue : PayableState.open;
            if (on <= item.discountThrough) discount = discountRaw(gross, entry.terms);
        }
        item.discount = amount(item.gross, discount);
        item.payable = amount(item.gross, item.canSettle ? gross - discount : 0);
        return item;
    }

    /// Current source status with terms evaluated on the supplied business date.
    Outcome!Payable review(TenantId tenant, PayableKey key, Date on,
        ErrorContext context = ErrorContext.init) {
        if (tenant != owner || key !in entries || on == Date.init || on.year < 1 || on.year > 9999)
            return reject("unknown", context);
        auto entry = entries[key];
        auto item = entry.item;
        if (item.state == PayableState.settled) return Outcome!Payable.ok(item);
        SupplierInvoice invoice;
        auto standing = lookup(owner, item.orderId, key.invoice, invoice);
        if (invoice.tenantId != owner || invoice.orderId != item.orderId || invoice.id != key.invoice ||
            invoice.supplierId != key.supplier || invoice.total.currencyCode != item.gross.currencyCode ||
            invoice.total.amount.raw != item.gross.amount.raw)
            standing = InvoiceStanding.unknown;
        return Outcome!Payable.ok(assess(entry, on, standing));
    }

    /// Blocked amounts remain outstanding. Preserve entry order and separate currencies.
    Payable[] openItems(TenantId tenant, BusinessPartnerId supplier, Date on) {
        Payable[] result;
        if (tenant != owner) return result;
        foreach (key; sequence) {
            if (key.supplier != supplier) continue;
            auto current = review(tenant, key, on);
            if (current.isErr) continue;
            auto item = current.value();
            if (item.state != PayableState.settled && item.state != PayableState.credited)
                result ~= item;
        }
        return result;
    }

    /// Record external full settlement. No bank transfer is initiated.
    Outcome!Payable settle(TenantId tenant, PayableKey key, Date on, string reference,
        QuoteTotal paid, ErrorContext context = ErrorContext.init) {
        auto current = review(tenant, key, on, context);
        if (current.isErr) return current;
        auto item = current.value();
        if (!item.canSettle || !reference.length || reference != reference.strip ||
            reference in settlements || paid.currencyCode != item.gross.currencyCode ||
            paid.amount.raw != item.payable.amount.raw)
            return reject("settlement", context);
        item.state = PayableState.settled;
        item.paid = paid;
        item.payable = amount(item.gross, 0);
        item.settledOn = on;
        item.settlementId = reference;
        settlements[reference] = true;
        entries[key].item = item;
        return Outcome!Payable.ok(item);
    }
}

unittest {
    final class Source {
        SupplierInvoice invoice;
        InvoiceStanding status = InvoiceStanding.payable;
        InvoiceStanding read(TenantId tenant, PurchaseOrderId order, SupplierInvoiceId number,
            out SupplierInvoice result) @safe {
            result = invoice;
            result.id = number;
            return status;
        }
    }
    auto source = new Source;
    auto t = TenantId("t");
    auto other = TenantId("foreign");
    auto supplier = BusinessPartnerId("S");
    auto order = PurchaseOrderId("PO");
    auto key = PayableKey(supplier, SupplierInvoiceId("INV"));
    auto book = new PayablesLedger(t, &source.read);
    QuoteTotal eur(long value) {
        return QuoteTotal(QuoteTotal.Amount.fromRaw(value), "EUR");
    }
    auto gross = eur(100_250_000);
    source.invoice = SupplierInvoice(t, key.invoice, order, supplier, null, gross);
    auto start = Date(2028, 2, 19);
    auto terms = PaymentTerms(30, 10, 200, 2);
    assert(book.post(other, order, key, start, terms).isErr);
    assert(book.post(t, order, key, start, PaymentTerms(5, 6, 200)).isErr);
    assert(book.post(t, order, key, start, PaymentTerms(30, 5, 10_000)).isErr);
    assert(book.post(t, order, key, start, PaymentTerms(30, 5, 200, 1)).isErr);
    auto first = book.post(t, order, key, start, terms).value();
    assert(first.discountThrough == Date(2028, 2, 29) && first.due == Date(2028, 3, 20));
    assert(book.post(t, order, key, start, terms).isErr);
    assert(book.review(other, key, start).isErr);
    assert(book.review(t, key, Date(2028, 2, 18)).value().state == PayableState.blocked);
    auto last = book.review(t, key, first.discountThrough).value();
    assert(last.discount.amount.raw == 2_010_000 && last.payable.amount.raw == 98_240_000);
    assert(book.review(t, key, Date(2028, 3, 1)).value().discount.amount.raw == 0);
    assert(book.review(t, key, first.due).value().state == PayableState.open);
    assert(book.review(t, key, Date(2028, 3, 21)).value().state == PayableState.overdue);
    source.status = InvoiceStanding.blocked;
    assert(book.openItems(t, supplier, start)[0].state == PayableState.blocked);
    assert(book.settle(t, key, start, "P", last.payable).isErr);
    source.status = InvoiceStanding.payable;
    source.invoice.total = eur(1);
    assert(!book.review(t, key, start).value().canSettle);
    source.invoice.total = gross;
    assert(book.settle(t, key, start, "P", gross).isErr);
    assert(book.settle(t, key, start, "P", QuoteTotal(last.payable.amount, "USD")).isErr);
    auto settled = book.settle(t, key, start, "P", last.payable).value();
    assert(settled.paid.amount.raw == 98_240_000 && settled.payable.amount.raw == 0);
    assert(book.settle(t, key, start, "again", last.payable).isErr);
    assert(!book.openItems(t, supplier, start).length);
    auto second = PayableKey(supplier, SupplierInvoiceId("INV-2"));
    assert(book.post(t, order, second, start, PaymentTerms(0)).isOk);
    assert(book.settle(t, second, start, "P", gross).isErr);
    source.status = InvoiceStanding.credited;
    assert(book.review(t, second, start).value().state == PayableState.credited);
    assert(!book.openItems(t, supplier, start).length);
    assert(book.settle(t, second, start, "Q", gross).isErr);
    source.status = InvoiceStanding.payable;
    source.invoice.total = eur(long.max);
    auto large = PayableKey(supplier, SupplierInvoiceId("max"));
    auto checked = book.post(t, order, large, start, PaymentTerms(30, 5, 5000)).value();
    assert(checked.discount.amount.raw == long.max / 2 + 1);
}
