// SPDX-License-Identifier: Apache-2.0
module uim.domains.inventory.planning;

import uim.domains.inventory : MeasuredStock, StockBalanceId;
import uim.domains.domain.snapshots : validateSnapshot;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.domains.domain.validation : validatedDomainValue;
import uim.domains.measurement : StockUnit, Amount, MeasuredQuantity;
import uim.foundation.core.errors : Outcome, ErrorContext;

@safe:

struct StockLimits {
    TenantId tenantId;
    StockBalanceId stockId;
    StockUnit unit;
    Amount minimum;
    Amount reorderPoint;
}

struct StockAssessment {
    MeasuredQuantity available;
    bool belowMinimum;
    bool reorder;
}

/// Evaluate one exact stock key, including any batch, serial and bin.
Outcome!StockAssessment assessStock(TenantId tenant, MeasuredStock stock, StockLimits limits,
    ErrorContext context = ErrorContext.init) {
    auto result = validateSnapshot(tenant, stock);
    StockAssessment assessment;
    if (limits.tenantId != tenant || limits.stockId != stock.id || limits.unit != stock.unit)
        result.addError("stock.limits.scope", "limits", "Limits must match tenant, stock and unit");
    if (!result.isValid)
        return validatedDomainValue(assessment, result, context);
    MeasuredQuantity(limits.unit, limits.minimum).validate(result, "minimum", true);
    MeasuredQuantity(limits.unit, limits.reorderPoint).validate(result, "reorderPoint", true);
    if (limits.minimum.raw > limits.reorderPoint.raw)
        result.addError("stock.limits.order", "reorderPoint", "Reorder point is below minimum");
    const free = stock.onHand.raw - stock.reserved.raw;
    assessment.available = MeasuredQuantity(stock.unit, Amount.fromRaw(free));
    assessment.belowMinimum = free < limits.minimum.raw;
    assessment.reorder = free <= limits.reorderPoint.raw;
    return validatedDomainValue(assessment, result, context);
}

unittest {
    import uim.domains.inventory : StockKey;
    auto t = TenantId("t");
    auto id = StockBalanceId(StockKey("W", "P", "", "", "01", "L1", "B1"));
    auto stock = MeasuredStock(t, id, StockUnit.kilogram, Amount.fromRaw(500), Amount.fromRaw(100));
    auto limits = StockLimits(t, id, stock.unit, Amount.fromRaw(200), Amount.fromRaw(400));
    auto exact = assessStock(t, stock, limits).value();
    assert(exact.reorder && !exact.belowMinimum && exact.available.amount.raw == 400);
    stock.reserved = Amount.fromRaw(301);
    assert(assessStock(t, stock, limits).value().belowMinimum);
    stock.reserved = Amount.init;
    assert(!assessStock(t, stock, limits).value().reorder);
    limits.minimum = Amount.fromRaw(401);
    assert(assessStock(t, stock, limits).isErr);
    limits.minimum = Amount.init;
    limits.tenantId = TenantId("other");
    assert(assessStock(t, stock, limits).isErr);
    stock.id = StockBalanceId(StockKey("W", "P", "", "", "", "L1", "B1"));
    assert(!validateSnapshot(t, stock).isValid);
    stock.id = StockBalanceId(StockKey("W", "P", "", "", "01", "", "B1"));
    assert(!validateSnapshot(t, stock).isValid);
}
