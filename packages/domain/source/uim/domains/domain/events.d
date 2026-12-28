// SPDX-License-Identifier: Apache-2.0
module uim.domains.domain.events;

import std.datetime.systime : SysTime;
import uim.foundation.core.identifiers : Id;
import uim.foundation.core.clock : IClock, FixedClock;
import uim.foundation.core.uuid : IIdGenerator;
import uim.foundation.core.validation : ValidationResult;

alias DomainEventId = Id!"uim.domains.domain.event";
alias DomainCorrelationId = Id!"uim.domains.domain.correlation";

/// Transport-neutral event envelope. Stream revision is assigned by the
/// aggregate/application, not inferred from wall-clock time.
/// Payloads must be snapshots; this envelope does not deep-copy reference data.
struct DomainEvent(TPayload, TAggregateId, TTenantId) {
    DomainEventId eventId;
    TTenantId tenantId;
    TAggregateId aggregateId;
    string eventType;
    uint schemaVersion;
    ulong aggregateRevision;
    SysTime occurredAt;
    DomainCorrelationId correlationId;
    DomainEventId causationId;
    TPayload payload;
}

/// Legacy IDs expose isEmpty. Typed IDs distinguish zero from unassigned.
private bool missingEventId(T)(const ref T id) @safe {
    static if (__traits(compiles, { bool empty = id.isEmpty; }))
        return id.isEmpty;
    else
        return !id.isAssigned();
}

/// Check envelope metadata. Payload rules belong to the owning domain.
ValidationResult validateEvent(P, A, T)(const ref DomainEvent!(P, A, T) event) @safe {
    ValidationResult result;
    if (event.eventId.isEmpty)
        result.addError("required", "eventId", "Event identifier required");
    if (missingEventId(event.tenantId))
        result.addError("required", "tenantId", "Tenant identifier required");
    if (missingEventId(event.aggregateId))
        result.addError("required", "aggregateId", "Aggregate identifier required");
    if (event.eventType.length == 0)
        result.addError("required", "eventType", "Event type required");
    if (event.schemaVersion == 0)
        result.addError("positive", "schemaVersion", "Schema version must be positive");
    if (event.aggregateRevision == 0)
        result.addError("positive", "aggregateRevision", "Aggregate revision must be positive");
    if (!event.causationId.isEmpty && event.causationId == event.eventId)
        result.addError("self_reference", "causationId", "Event cannot cause itself");
    return result;
}

/// Create metadata with injectable infrastructure. Does not publish or persist.
/// Reject invalid metadata before returning; callers must revalidate after mutation.
DomainEvent!(P, A, T) createDomainEvent(P, A, T)(
    P payload, A aggregateId, T tenantId, string eventType,
    uint schemaVersion, ulong aggregateRevision, IClock clock,
    IIdGenerator generator, DomainCorrelationId correlation = DomainCorrelationId.init,
    DomainEventId causation = DomainEventId.init) @safe {
    if (clock is null || generator is null)
        throw new Exception("Event clock and identifier generator required");
    if (missingEventId(tenantId) || missingEventId(aggregateId) || eventType.length == 0 ||
        schemaVersion == 0 || aggregateRevision == 0)
        throw new Exception("Invalid domain event metadata");
    auto id = DomainEventId(generator.newId());
    if (id.isEmpty || id == causation)
        throw new Exception("Invalid domain event identifier or causation");
    return DomainEvent!(P, A, T)(id, tenantId,
        aggregateId, eventType, schemaVersion, aggregateRevision, clock.now(),
        correlation, causation, payload);
}

@safe unittest {
    import std.datetime : DateTime;
    import std.datetime.timezone : UTC;
    import std.exception : assertThrown;
    alias Tenant = Id!"tenant";
    alias Aggregate = Id!"order";
    struct OrderCreated { int quantity; }
    final class TestGenerator : IIdGenerator {
        string value = "event-1";
        override string newId() @safe { return value; }
    }
    auto time = SysTime(DateTime(2026, 1, 1), UTC());
    auto clock = new FixedClock(time);
    auto generator = new TestGenerator;
    auto event = createDomainEvent(OrderCreated(2), Aggregate("order-1"),
        Tenant("tenant-1"), "order.created", 1, 1, clock, generator,
        DomainCorrelationId("request-1"));
    assert(validateEvent(event).isValid);
    assert(event.occurredAt == time && event.eventId.value == "event-1");
    assert(event.payload.quantity == 2 && event.correlationId.value == "request-1");
    event.causationId = event.eventId;
    assert(!validateEvent(event).isValid);
    event.causationId = DomainEventId.init;
    event.tenantId = Tenant.init;
    event.schemaVersion = 0;
    assert(validateEvent(event).issues.length == 2);
    auto empty = typeof(event).init;
    assert(!validateEvent(empty).isValid);
    assertThrown!Exception(createDomainEvent(OrderCreated(2), Aggregate("a"),
        Tenant("t"), "order.created", 1, 1, null, generator));
    assertThrown!Exception(createDomainEvent(OrderCreated(2), Aggregate("a"),
        Tenant.init, "order.created", 1, 1, clock, generator));
    assertThrown!Exception(createDomainEvent(OrderCreated(2), Aggregate.init,
        Tenant("t"), "order.created", 1, 1, clock, generator));
    assertThrown!Exception(createDomainEvent(OrderCreated(2), Aggregate("a"),
        Tenant("t"), "", 1, 1, clock, generator));
    assertThrown!Exception(createDomainEvent(OrderCreated(2), Aggregate("a"),
        Tenant("t"), "order.created", 0, 1, clock, generator));
    assertThrown!Exception(createDomainEvent(OrderCreated(2), Aggregate("a"),
        Tenant("t"), "order.created", 1, 0, clock, generator));
    assertThrown!Exception(createDomainEvent(OrderCreated(2), Aggregate("a"),
        Tenant("t"), "order.created", 1, 1, clock, generator,
        DomainCorrelationId.init, DomainEventId("event-1")));
    import uim.foundation.core.typedidentifier : StringId, LongId, TypedIdentifier;
    alias TenantKey = StringId!"tenant";
    alias RowId = LongId!"order";
    auto tenant = TenantKey.fromValue("000123");
    auto row = createDomainEvent(OrderCreated(2), RowId.fromValue(0L),
        tenant, "order.created", 1, 1, clock, generator);
    assert(validateEvent(row).isValid);
    assert(row.tenantId.value == "000123" && row.aggregateId.value == 0L);
    row.aggregateId = RowId.init;
    row.tenantId = TenantKey.init;
    assert(validateEvent(row).issues.length == 2);
    assertThrown!Exception(createDomainEvent(OrderCreated(2), RowId.init,
        tenant, "order.created", 1, 1, clock, generator));

    struct OrderKey {
        enum isIdentifierKey = true;
        string company;
        long number;
    }
    alias OrderId = TypedIdentifier!("order", OrderKey);
    auto order = OrderId.fromValue(OrderKey("0010", 42));
    auto composite = createDomainEvent(OrderCreated(2), order,
        tenant, "order.created", 1, 1, clock, generator);
    assert(validateEvent(composite).isValid);
    assert(composite.aggregateId.value.company == "0010");
    assertThrown!Exception(createDomainEvent(OrderCreated(2), order,
        TenantKey.init, "order.created", 1, 1, clock, generator));

    generator.value = "";
    assertThrown!Exception(createDomainEvent(OrderCreated(2), Aggregate("a"),
        Tenant("t"), "order.created", 1, 1, clock, generator));
}
