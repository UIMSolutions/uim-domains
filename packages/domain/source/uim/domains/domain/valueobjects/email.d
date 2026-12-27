// SPDX-License-Identifier: Apache-2.0
module uim.domains.domain.valueobjects.email;

/// Conservative ASCII mailbox profile: dot-atom local part and DNS-style
/// domain with at least two labels. No quoted local parts, address literals,
/// SMTPUTF8, DNS lookups, deliverability or ownership verification.
/// Preserve original spelling; equality is exact, not mailbox identity.
struct EmailAddress {
    private string text_;

    this(string text) @safe {
        if (!tryParse(text, this))
            throw new Exception("Invalid email address");
    }

    private static bool alphaNum(char c) @safe pure nothrow @nogc {
        return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
               (c >= '0' && c <= '9');
    }

    static bool isSyntaxValid(string text) @safe pure nothrow @nogc {
        if (text.length < 5 || text.length > 254) return false;
        size_t at = 0;
        while (at < text.length && text[at] != '@') ++at;
        if (at == 0 || at > 64 || at == text.length) return false;
        bool previousDot = true;
        foreach (c; text[0 .. at]) {
            if (c == '.') {
                if (previousDot) return false;
                previousDot = true;
            } else {
                bool allowed = alphaNum(c);
                foreach (special; "!#$%&'*+-/=?^_`{|}~")
                    if (c == special) allowed = true;
                if (!allowed) return false;
                previousDot = false;
            }
        }
        if (previousDot) return false;
        auto domain = text[at + 1 .. $];
        if (domain.length == 0 || domain.length > 253) return false;
        size_t labelLength = 0;
        bool seenDot = false;
        char previous = 0;
        foreach (c; domain) {
            if (c == '.') {
                if (labelLength == 0 || previous == '-') return false;
                labelLength = 0;
                seenDot = true;
            } else {
                if (!alphaNum(c) && c != '-') return false;
                if (labelLength == 0 && c == '-') return false;
                if (++labelLength > 63) return false;
            }
            previous = c;
        }
        return seenDot && labelLength != 0 && previous != '-';
    }

    static bool tryParse(string text, out EmailAddress result) @safe pure nothrow @nogc {
        if (!isSyntaxValid(text)) return false;
        result.text_ = text;
        return true;
    }

    bool isValid() const @safe pure nothrow @nogc { return text_.length != 0; }
    string toString() const @safe pure nothrow @nogc { return text_; }
    bool opEquals(const EmailAddress other) const @safe pure nothrow @nogc {
        return text_ == other.text_;
    }
}

@safe unittest {
    import std.exception : assertThrown;
    auto address = EmailAddress("Jane+tag@example.org");
    assert(address.isValid && address.toString() == "Jane+tag@example.org");
    assert(address == EmailAddress("Jane+tag@example.org"));
    assert(address != EmailAddress("jane+tag@example.org"));
    assert(!EmailAddress.init.isValid);
    foreach (invalid; ["", "@example.org", "a@b", "a@@b.org", ".a@b.org",
        "a..b@c.org", "a.@b.org", "a@-b.org", "a@b-.org", "a@b..org",
        "a@b.org.", "a@b.org\n", "a b@c.org", "a@b_.org", "ä@b.org"]) {
        assert(!EmailAddress.tryParse(invalid, address));
        assert(!address.isValid);
        assertThrown!Exception(EmailAddress(invalid));
    }
    assert(EmailAddress.tryParse("a@xn--bcher-kva.de", address));
}
