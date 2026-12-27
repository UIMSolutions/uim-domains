// SPDX-License-Identifier: Apache-2.0
module uim.domains.domain.valueobjects.country;

/// Syntactically valid two-letter uppercase country code.
/// This value object does not establish ISO 3166-1 assignment, territorial
/// status, address validity or any security/authorization classification.
struct CountryCode {
    private string code_;

    this(string code) @safe {
        if (!tryParse(code, this))
            throw new Exception("Country must be a two-letter uppercase code");
    }

    static bool tryParse(string code, out CountryCode result) @safe pure nothrow @nogc {
        if (code.length != 2) return false;
        foreach (c; code)
            if (c < 'A' || c > 'Z') return false;
        result.code_ = code;
        return true;
    }

    bool isValid() const @safe pure nothrow @nogc { return code_.length == 2; }
    string toString() const @safe pure nothrow @nogc { return code_; }
    bool opEquals(const CountryCode other) const @safe pure nothrow @nogc {
        return code_ == other.code_;
    }
}

@safe unittest {
    import std.exception : assertThrown;
    assert(!CountryCode.init.isValid);
    auto code = CountryCode("DE");
    assert(code.isValid && code.toString() == "DE");
    assert(code == CountryCode("DE"));
    assert(code != CountryCode("FR"));
    assert(CountryCode.tryParse("US", code) && code.toString() == "US");
    foreach (invalid; ["", "D", "DEU", "de", " DE", "D1", "D\0", "DÉ"]) {
        code = CountryCode("DE");
        assert(!CountryCode.tryParse(invalid, code) && !code.isValid);
        assertThrown!Exception(CountryCode(invalid));
    }
    assert(CountryCode("ZZ").isValid); // syntax only; not a country registry
}
