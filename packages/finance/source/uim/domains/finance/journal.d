// SPDX-License-Identifier: Apache-2.0
module uim.domains.finance.journal;

import std.datetime.date : Date;
import std.string : strip;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.domains.procurement : QuoteTotal;
import uim.domains.domain.validation : validatedDomainValue;
import uim.foundation.core.errors : Outcome, ErrorContext;
import uim.foundation.core.validation : ValidationResult;

@safe:

enum AccountKind { unset, asset, liability, equity, income, expense }
enum PostingSide { unset, debit, credit }
enum JournalSource { manual, invoice, settlement, creditNote }

struct Account {
    string code;
    string name;
    AccountKind kind;
}

struct PayableAccounts {
    string purchases;
    string creditors;
    string bank;
    string discounts;
}

struct JournalLine {
    string account;
    PostingSide side;
    QuoteTotal amount;
}

struct JournalDocument {
    size_t number;
    Date postedOn;
    string reference;
    JournalSource source;
    string supplier;
    string invoice;
    JournalLine[] lines;
}

struct AccountTotals {
    long debitRaw;
    long creditRaw;
    long netDebitRaw() const { return debitRaw - creditRaw; }
}

/// A tenant journal. Serialize mutations and persist the journal with its source ledger.
final class GeneralLedger {
    private struct Period { Date first; Date last; bool closed; }
    private struct BalanceKey { string code; string currency; }
    private struct Origin { JournalSource source; string supplier; string invoice; }
    private TenantId owner;
    private Period[] periods;
    private Account[string] accounts;
    private AccountTotals[BalanceKey] totals;
    private JournalDocument[] journal;
    private bool[string] manualReferences;
    private bool[string] paymentReferences;
    private bool[Origin] origins;

    this(TenantId tenant) {
        if (!tenant.isAssigned || !tenant.value.strip.length)
            throw new Exception("Journal tenant required");
        owner = tenant;
    }

    private static bool valid(string value) {
        return value.length != 0 && value == value.strip;
    }

    bool addAccount(TenantId tenant, Account account) {
        if (tenant != owner || !valid(account.code) || !account.name.strip.length ||
            account.kind <= AccountKind.unset || account.kind > AccountKind.expense ||
            account.code in accounts) return false;
        accounts[account.code] = account;
        return true;
    }

    bool findAccount(TenantId tenant, string code, out Account account) {
        if (tenant != owner || code !in accounts) return false;
        account = accounts[code];
        return true;
    }

    bool openPeriod(TenantId tenant, Date first, Date last) {
        if (tenant != owner || first == Date.init || first.year < 1 ||
            last.year > 9999 || last < first) return false;
        foreach (period; periods)
            if (first <= period.last && last >= period.first) return false;
        periods ~= Period(first, last);
        return true;
    }

    bool closePeriod(TenantId tenant, Date first) {
        if (tenant != owner) return false;
        foreach (ref period; periods) {
            if (period.first == first && !period.closed) {
                period.closed = true;
                return true;
            }
        }
        return false;
    }

    private bool openOn(Date on) {
        foreach (period; periods)
            if (period.first <= on && on <= period.last) return !period.closed;
        return false;
    }

    bool findDocument(TenantId tenant, size_t number, out JournalDocument document) {
        if (tenant != owner || !number || number > journal.length) return false;
        document = journal[number - 1];
        document.lines = document.lines.dup;
        return true;
    }

    bool accountTotals(TenantId tenant, string code, string currency, out AccountTotals result) {
        if (tenant != owner) return false;
        auto key = BalanceKey(code, currency);
        if (key !in totals) return false;
        result = totals[key];
        return true;
    }

    private static Outcome!size_t reject(string code, ErrorContext context) {
        ValidationResult result;
        result.addError("finance.journal." ~ code, "journal", "Journal posting rejected");
        return validatedDomainValue(size_t.init, result, context);
    }

    Outcome!size_t post(TenantId tenant, Date on, string reference, JournalLine[] lines,
        ErrorContext context = ErrorContext.init) {
        if (tenant != owner || !valid(reference) || reference in manualReferences)
            return reject("reference", context);
        auto result = append(JournalDocument(0, on, reference, JournalSource.manual, "", "", lines), context);
        if (result.isOk) manualReferences[reference] = true;
        return result;
    }

    package bool accepts(TenantId tenant, PayableAccounts map) {
        if (tenant != owner || map.purchases == map.discounts) return false;
        foreach (code; [map.purchases, map.creditors, map.bank, map.discounts])
            if (code !in accounts) return false;
        auto purchases = accounts[map.purchases].kind;
        auto discount = accounts[map.discounts].kind;
        return (purchases == AccountKind.expense || purchases == AccountKind.asset) &&
            accounts[map.creditors].kind == AccountKind.liability &&
            accounts[map.bank].kind == AccountKind.asset && map.bank != map.purchases &&
            (discount == AccountKind.income || discount == AccountKind.expense);
    }

    package Outcome!size_t transfer(TenantId tenant, JournalDocument doc, ErrorContext context) {
        alias S = JournalSource;
        auto origin = Origin(doc.source, doc.supplier, doc.invoice);
        if (tenant != owner || !valid(doc.reference) || !valid(doc.supplier) || !valid(doc.invoice) ||
            doc.source == S.manual || origin in origins) return reject("origin", context);
        if (doc.source != S.invoice && (Origin(S.invoice, doc.supplier, doc.invoice) !in origins ||
            Origin(S.settlement, doc.supplier, doc.invoice) in origins ||
            Origin(S.creditNote, doc.supplier, doc.invoice) in origins))
            return reject("state", context);
        if (doc.source == S.settlement && doc.reference in paymentReferences)
            return reject("payment", context);
        auto result = append(doc, context);
        if (result.isOk) {
            origins[origin] = true;
            if (doc.source == S.settlement) paymentReferences[doc.reference] = true;
        }
        return result;
    }

    private Outcome!size_t append(JournalDocument doc, ErrorContext context) {
        if (!openOn(doc.postedOn)) return reject("period", context);
        if (doc.lines.length < 2) return reject("lines", context);
        auto currency = doc.lines[0].amount.currencyCode;
        AccountTotals[BalanceKey] pending;
        long debits, credits;
        foreach (line; doc.lines) {
            auto raw = line.amount.amount.raw;
            if (line.account !in accounts || !line.amount.isValid || raw <= 0 ||
                line.amount.currencyCode != currency) return reject("line", context);
            auto key = BalanceKey(line.account, currency.toString());
            if (key !in pending) pending[key] = totals.get(key, AccountTotals.init);
            auto value = pending[key];
            if (line.side == PostingSide.debit) {
                if (raw > long.max - debits || raw > long.max - value.debitRaw)
                    return reject("overflow", context);
                debits += raw;
                value.debitRaw += raw;
            } else if (line.side == PostingSide.credit) {
                if (raw > long.max - credits || raw > long.max - value.creditRaw)
                    return reject("overflow", context);
                credits += raw;
                value.creditRaw += raw;
            } else return reject("side", context);
            pending[key] = value;
        }
        if (debits != credits || pending.length < 2) return reject("balance", context);
        doc.lines = doc.lines.dup;
        doc.number = journal.length + 1;
        journal ~= doc;
        foreach (key, value; pending) totals[key] = value;
        return Outcome!size_t.ok(doc.number);
    }
}
