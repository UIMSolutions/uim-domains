// SPDX-License-Identifier: Apache-2.0
module uim.domain.valueobjects.money;

import uim.foundation.types.numeric.decimal : FixedDecimal;

/// Monetary value with explicit decimal scale and currency code.
/// Code validation is syntactic only, not an ISO 4217 registry lookup.
/// No implicit conversion, FX conversion or currency-specific rounding.
struct Money(uint Scale = 6) if (Scale <= 18) {
    alias Amount = FixedDecimal!Scale;
    private Amount amount_;
    private string currency_;

    this(Amount amount, string currency) {
        if (currency.length != 3)
            throw new Exception("Currency must be a three-letter uppercase code");
        foreach (c; currency)
            if (c < 'A' || c > 'Z')
                throw new Exception("Currency must be a three-letter uppercase code");
        amount_ = amount;
        currency_ = currency;
    }

    bool isValid() const pure nothrow @nogc { return currency_.length == 3; }
    Amount amount() const { return amount_; }
    string currency() const { return currency_; }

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
        return amount_.toString() ~ " " ~ currency_;
    }
}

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
    assertThrown!Exception(M.init + a);
    assertThrown!Exception(a + M(A.init, "USD"));
    assertThrown!Exception(M(A.init, "eur"));
    assertThrown!Exception(M(A.init, "EU"));
    assertThrown!Exception(M(A.init, "EU1"));
    assertThrown!DecimalException(M(A.fromRaw(long.max), "EUR") + a);
}
