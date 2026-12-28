// SPDX-License-Identifier: Apache-2.0
module uim.domains.businesspartner;

import std.string : strip;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.foundation.core.typedidentifier : StringId;
import uim.foundation.core.validation : ValidationResult;
public import uim.domains.domain.snapshots : validateSnapshot, validatedSnapshot, createSnapshotEvent;

@safe:

alias BusinessPartnerId = StringId!("uim.domains.businesspartner.BusinessPartner");

struct BusinessPartner {
    enum snapshotType = "businesspartner.BusinessPartner.snapshot";
    TenantId tenantId;
    BusinessPartnerId id;
    string displayName;

    /// Additional field rules called by validateSnapshot after the tenant check.
    void validateFields(ref ValidationResult result) const {
        if (displayName.strip.length == 0)
            result.addError("partner.name.required", "displayName", "Display name is required");
    }
}

unittest {
    import std.datetime.systime : SysTime;
    import uim.foundation.core.clock : FixedClock;
    import uim.foundation.core.uuid : IIdGenerator;
    import uim.foundation.core.errors : ErrorContext;
    import uim.domains.domain.events : validateEvent;

    final class Generator : IIdGenerator {
        size_t calls;
        override string newId() @safe { ++calls; return "event-1"; }
    }
    auto tenant = TenantId("t1");
    auto candidate = BusinessPartner(tenant, BusinessPartnerId("00017"), "Example GmbH");
    auto generator = new Generator;
    auto clock = new FixedClock(SysTime.init);
    auto denied = createSnapshotEvent(TenantId("t2"), candidate, 1, clock, generator,
        ErrorContext("snapshot", "req-1"));
    assert(denied.isErr && denied.error().context.correlationId == "req-1");
    assert(denied.error().issues[0].code == "snapshot.tenant.scope");
    assert(createSnapshotEvent(tenant, candidate, 0, clock, generator).isErr);
    assert(generator.calls == 0);
    assert(validatedSnapshot(tenant, candidate).isOk);
    auto event = createSnapshotEvent(tenant, candidate, 2, clock, generator).value();
    assert(validateEvent(event).isValid && generator.calls == 1);
    assert(event.tenantId == tenant && event.aggregateId == candidate.id);
    assert(event.eventType == BusinessPartner.snapshotType && event.aggregateRevision == 2);
    assert(event.aggregateId.value == "00017");
    candidate.displayName = " ";
    assert(!validateSnapshot(tenant, candidate).isValid);
    assert(createSnapshotEvent(tenant, candidate, 3, clock, generator).isErr);
    assert(generator.calls == 1 && event.payload.id == event.aggregateId);
    candidate.id = BusinessPartnerId.init;
    assert(validateSnapshot(tenant, candidate).issues[0].field == "id");
}
