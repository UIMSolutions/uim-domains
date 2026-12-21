/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.events.types.ids.tenantentry;

import uim.foundation.core.datatypes.identifiers.typed : StringId;


@safe:

alias TenantEntryId = StringId!"TenantEntry";
mixin(stringIdFunctions("TenantEntryId"));
///
unittest {
    auto id = TenantEntryId("abc");
    assert(id.value == "abc");

    auto id2 = TenantEntryId("abc");
    assert(id2.value == "abc");

    assert(toTenantEntryId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}


alias TenantEntryId = StringId!"uim.domains.events.TenantEntryId";
