// SPDX-License-Identifier: Apache-2.0
module uim.domains.domain.valueobjects.money;

import uim.foundation.types.numeric.decimal : FixedDecimal;
import uim.domains.domain.valueobjects.currency : CurrencyCode;

/// Monetary value with explicit decimal scale and currency code.
/// Code validation is syntactic only, not an ISO 4217 registry lookup.
/// No implicit conversion, FX conversion or currency-specific rounding.
struct Money(uint Scale = 6) if (Scale <= 18) {
    alias Amount = FixedDecimal!Scale;
    private Amount amount_;
    private CurrencyCode currency_;

    this(Amount amount, string currency) @safe {
        this(amount, CurrencyCode(currency));
    }

    this(Amount amount, CurrencyCode currency) @safe {
        if (!currency.isValid)
            throw new Exception("Currency must be a three-letter uppercase code");
        amount_ = amount;
        currency_ = currency;
    }

    bool isValid() const @safe pure nothrow @nogc { return currency_.isValid; }
    Amount amount() const @safe { return amount_; }
    string currency() const { return currency_.toString(); }
    CurrencyCode currencyCode() const @safe { return currency_; }

    Money opBinary(string op)(Money other) const if (op == "+" || op == "-") {
        if (!isValid || !other.isValid || currency_ != other.currency_)
            throw new Exception("Monetary arithmetic requires matching valid currencies");
        static if (op == "+") return Money(amount_ + other.amount_, currency_);
        else return Money(amount_ - other.amount_, currency_);
    }

    bool opEquals(const Money other) const {
        return amount_.raw == other.amount_.raw && currency_ == other.currency_;
    }

    string toString() const {
        if (!isValid) throw new Exception("Uninitialized monetary value");
        return amount_.toString() ~ " " ~ currency_.toString();
    }
}
///
unittest {
    import std.exception : assertThrown;
    import uim.foundation.types.numeric.decimal : DecimalException;
    alias M = Money!2;
    alias A = M.Amount;
    auto a = M(A.parse("0.10"), "EUR");
    auto b = M(A.parse("0.20"), "EUR");
    assert((a + b).toString() == "0.30 EUR");
    assert((a - b).toString() == "-0.10 EUR");
    assert(a == M(A.parse("0.10"), "EUR"));
    assert(a != M(A.parse("0.10"), "USD"));
    auto same = M(A.parse("0.10"), "EUR");
    const frozen = same;
    assert(a == same && a == frozen);
    assert(M(A.parse("0.10"), "EUR") == a);
    assert(a != M(A.parse("0.11"), "EUR"));
    assert(!M.init.isValid);
    assert(a.currency() == "EUR" && a.currencyCode() == CurrencyCode("EUR"));
    assert(a == M(A.parse("0.10"), CurrencyCode("EUR")));
    assertThrown!Exception(M(A.init, CurrencyCode.init));
    assertThrown!Exception(M.init + a);
    assertThrown!Exception(a + M(A.init, "USD"));
    assertThrown!Exception(M(A.init, "eur"));
    assertThrown!Exception(M(A.init, "EU"));
    assertThrown!Exception(M(A.init, "EU1"));
    assertThrown!DecimalException(M(A.fromRaw(long.max), "EUR") + a);
}
