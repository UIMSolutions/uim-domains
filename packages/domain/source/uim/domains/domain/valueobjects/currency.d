// SPDX-License-Identifier: Apache-2.0
module uim.domains.domain.valueobjects.currency;

/// Syntactically valid three-letter uppercase currency code.
/// Does not assert registration, legal tender status or minor-unit precision.
struct CurrencyCode {
    private string code_;

    this(string code) @safe {
        if (!tryParse(code, this))
            throw new Exception("Currency must be a three-letter uppercase code");
    }

    static bool tryParse(string code, out CurrencyCode result) @safe pure nothrow @nogc {
        if (code.length != 3) return false;
        foreach (c; code)
            if (c < 'A' || c > 'Z') return false;
        result.code_ = code;
        return true;
    }

    bool isValid() const @safe pure nothrow @nogc { return code_.length == 3; }
    string toString() const @safe pure nothrow @nogc { return code_; }
    bool opEquals(const CurrencyCode other) const @safe pure nothrow @nogc {
        return code_ == other.code_;
    }
}

@safe unittest {
    import std.exception : assertThrown;
    assert(!CurrencyCode.init.isValid);
    auto eur = CurrencyCode("EUR");
    assert(eur.isValid && eur.toString() == "EUR");
    assert(eur == CurrencyCode("EUR"));
    assert(eur != CurrencyCode("USD"));
    assert(CurrencyCode.tryParse("JPY", eur) && eur.toString() == "JPY");
    foreach (invalid; ["", "EU", "EURR", "eur", " EUR", "EU1", "€UR"]) {
        eur = CurrencyCode("EUR");
        assert(!CurrencyCode.tryParse(invalid, eur) && !eur.isValid);
        assertThrown!Exception(CurrencyCode(invalid));
    }
    assert(CurrencyCode("ZZZ").isValid); // syntax only
}
