// SPDX-License-Identifier: Apache-2.0
module uim.domains.domain.entities.aggregate_state;

import uim.domains.domain.events : DomainEvent, DomainEventId, validateEvent;

/// Composable state for a single aggregate stream, not an event store.
/// A revision counts accepted events; persistedRevision marks the acknowledged
/// prefix. The caller must commit state and events atomically before acknowledging.
/// Payloads must be detached snapshots; copying the envelope is shallow.
struct AggregateState(P, A, T) {
    alias Event = DomainEvent!(P, A, T);
    private A aggregate;
    private T tenant;
    private ulong current;
    private ulong persisted;
    private Event[] pending;

    this(A aggregateId, T tenantId, ulong persistedRevision = 0) @safe {
        if (aggregateId.isEmpty || tenantId.isEmpty)
            throw new Exception("Aggregate and tenant identifiers required");
        aggregate = aggregateId;
        tenant = tenantId;
        current = persistedRevision;
        persisted = persistedRevision;
    }

    A aggregateId() const @safe { return aggregate; }
    T tenantId() const @safe { return tenant; }
    ulong revision() const @safe { return current; }
    ulong persistedRevision() const @safe { return persisted; }

    /// Reject invalid metadata, incorrect stream, nonconsecutive revisions
    /// and duplicate pending event IDs before mutating state.
    bool record(Event event) @safe {
        if (aggregate.isEmpty || tenant.isEmpty ||
            !validateEvent(event).isValid ||
            event.aggregateId != aggregate || event.tenantId != tenant ||
            current == ulong.max || event.aggregateRevision != current + 1)
            return false;
        foreach (ref existing; pending)
            if (existing.eventId == event.eventId)
                return false;
        // Allocate independent storage to preserve value semantics when copied.
        pending = pending ~ event;
        current = event.aggregateRevision;
        return true;
    }

    /// Copy the envelope array, without deep-copying payload references.
    Event[] pendingEvents() @safe { return pending.dup; }

    /// Acknowledge only an exact current revision after durable commit.
    /// No implicit acknowledgement on read; failed persistence retains events.
    bool acknowledge(ulong committedRevision) @safe {
        if (aggregate.isEmpty || tenant.isEmpty || committedRevision != current)
            return false;
        pending = null;
        persisted = current;
        return true;
    }
}

@safe unittest {
    import uim.foundation.core.identifiers : Id;
    import uim.domains.domain.events : createDomainEvent;
    import uim.foundation.core.clock : FixedClock;
    import uim.foundation.core.uuid : IIdGenerator;
    import std.datetime : DateTime, SysTime;
    import std.datetime.timezone : UTC;

    alias A = Id!"aggregate";
    alias T = Id!"tenant";
    struct Changed { int quantity; }
    final class Generator : IIdGenerator {
        string value = "event-1";
        override string newId() @safe { return value; }
    }
    auto clock = new FixedClock(SysTime(DateTime(2026, 1, 1), UTC()));
    auto gen = new Generator;
    auto a = A("a");
    auto t = T("t");
    auto state = AggregateState!(Changed, A, T)(a, t, 3);
    auto event = createDomainEvent(Changed(2), a, t, "item.changed", 1, 4, clock, gen);
    assert(state.record(event));
    assert(state.revision == 4 && state.persistedRevision == 3);
    assert(!state.record(event));
    auto next = event;
    next.aggregateRevision = 5;
    assert(!state.record(next)); // duplicate pending ID
    next.eventId = DomainEventId("event-2");
    next.tenantId = T("other");
    assert(!state.record(next));
    next.tenantId = t;
    next.aggregateRevision = 6;
    assert(!state.record(next));
    next.aggregateRevision = 5;
    auto copy = state;
    assert(copy.record(next));
    assert(state.revision == 4 && state.pendingEvents.length == 1);
    auto snapshot = state.pendingEvents;
    snapshot[0].schemaVersion = 0;
    assert(state.pendingEvents[0].schemaVersion == 1);
    assert(!state.acknowledge(3));
    assert(state.pendingEvents.length == 1);
    assert(state.acknowledge(4));
    assert(state.persistedRevision == 4 && state.pendingEvents.length == 0);
    assert(state.record(next));
    assert(copy.pendingEvents.length == 2);
    auto empty = typeof(state).init;
    assert(!empty.record(event));
    assert(!empty.acknowledge(0));
}
