// SPDX-License-Identifier: Apache-2.0
module uim.domains.measurement;

import uim.foundation.core.validation : ValidationResult;
import uim.foundation.types.numeric.decimal : FixedDecimal;
public import uim.foundation.types.units : Quantity, Piece, Kilogram, Gram, Meter, Liter;

alias Amount = FixedDecimal!6;

/// Runtime discriminator for mixed-unit orders. Conversion stays explicit.
enum StockUnit : string {
    unset = "", piece = Piece.symbol, kilogram = Kilogram.symbol,
    gram = Gram.symbol, meter = Meter.symbol, liter = Liter.symbol
}

struct MeasuredQuantity {
    StockUnit unit;
    Amount amount;

    static MeasuredQuantity from(U)(Quantity!(U, 6) quantity) @safe
    if (is(U == Piece) || is(U == Kilogram) || is(U == Gram) ||
        is(U == Meter) || is(U == Liter)) {
        return MeasuredQuantity(cast(StockUnit) U.symbol, quantity.value);
    }

    void validate(ref ValidationResult result, string field, bool allowZero = false) const @safe {
        import uim.foundation.core.enums : isDeclaredEnumValue;
        if (unit == StockUnit.unset || !isDeclaredEnumValue(cast(StockUnit) unit))
            result.addError("quantity.unit", field, "A supported unit is required");
        if (amount.raw < 0 || (!allowZero && amount.raw == 0))
            result.addError("quantity.range", field,
                allowZero ? "Quantity cannot be negative" : "Quantity must be positive");
        if (unit == StockUnit.piece && amount.raw % 1_000_000 != 0)
            result.addError("quantity.piece", field, "Pieces must be whole");
    }
}

unittest {
    import std.exception : assertThrown;
    import uim.foundation.types.numeric.decimal : DecimalException;
    auto mass = MeasuredQuantity.from!Kilogram(Quantity!Kilogram.parse("1.234567"));
    assert(mass.unit == StockUnit.kilogram && mass.amount.raw == 1_234_567);
    assertThrown!DecimalException(Amount.parse("0.0000001"));
    ValidationResult result;
    MeasuredQuantity(StockUnit.piece, Amount.fromRaw(1)).validate(result, "count");
    MeasuredQuantity(cast(StockUnit) "unknown", Amount.fromRaw(-1)).validate(result, "bad");
    assert(result.issues.length == 3);
}
