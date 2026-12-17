// SPDX-License-Identifier: Apache-2.0
module uim.domain.events;

import std.datetime.systime : SysTime;
import uim.foundation.core.identifiers : Id;
import uim.foundation.core.clock : IClock;
import uim.foundation.core.uuid : IIdGenerator;

alias DomainEventId = Id!"domain-event";

/// Transport-neutral event envelope. The payload is a domain value; callers
/// must supply a snapshot rather than mutable shared state.
struct DomainEvent(TPayload, TAggregateId, TTenantId) {
    DomainEventId eventId;
    TAggregateId aggregateId;
    TTenantId tenantId;
    SysTime occurredAt;
    string eventType;
    uint schemaVersion;
    TPayload payload;
}

/// Construct an event with injected time and identity sources.
/// Invalid configuration is rejected before generating an event.
/// This does not publish or persist the event.
DomainEvent!(P, A, T) createDomainEvent(P, A, T)(
    P payload, A aggregateId, T tenantId, string eventType,
    uint schemaVersion, IClock clock, IIdGenerator generator) @safe {
    if (clock is null || generator is null)
        throw new Exception("Domain event requires clock and identifier generator");
    if (aggregateId.isEmpty || tenantId.isEmpty ||
        eventType.length == 0 || schemaVersion == 0)
        throw new Exception("Invalid domain event metadata");
    auto id = DomainEventId(generator.newId());
    if (id.isEmpty)
        throw new Exception("Domain event identifier is empty");
    return DomainEvent!(P, A, T)(id, aggregateId, tenantId,
        clock.now(), eventType, schemaVersion, payload);
}

@safe unittest {
    import std.datetime : DateTime;
    import std.datetime.timezone : UTC;
    import std.exception : assertThrown;
    import uim.foundation.core.clock : FixedClock;

    final class TestGenerator : IIdGenerator {
        string value = "event-1";
        string newId() @safe { return value; }
    }

    struct ProductCreated { string name; }
    alias ProductId = Id!"product";
    alias Tenant = Id!"tenant";
    auto time = SysTime(DateTime(2026, 1, 1), UTC());
    auto clock = new FixedClock(time);
    auto generator = new TestGenerator;
    auto product = ProductId("product-1");
    auto tenant = Tenant("tenant-1");
    auto payload = ProductCreated("Example");
    auto event = createDomainEvent(payload, product, tenant,
        "product.created", 1, clock, generator);
    assert(event.eventId == DomainEventId("event-1"));
    assert(event.aggregateId == product && event.tenantId == tenant);
    assert(event.occurredAt == time && event.schemaVersion == 1);
    assert(event.eventType == "product.created" && event.payload.name == "Example");
    assertThrown!Exception(createDomainEvent(payload, product, Tenant.init,
        "product.created", 1, clock, generator));
    assertThrown!Exception(createDomainEvent(payload, ProductId.init, tenant,
        "product.created", 1, clock, generator));
    assertThrown!Exception(createDomainEvent(payload, product, tenant,
        "", 1, clock, generator));
    assertThrown!Exception(createDomainEvent(payload, product, tenant,
        "product.created", 0, clock, generator));
    assertThrown!Exception(createDomainEvent(payload, product, tenant,
        "product.created", 1, null, generator));
    generator.value = "";
    assertThrown!Exception(createDomainEvent(payload, product, tenant,
        "product.created", 1, clock, generator));
}
