/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domain.types.ids.tenant;

import uim.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias TenantId = StringId!"Tenant";
mixin(stringIdFunctions("TenantId"));
///
unittest {
    writeln("Set TenantId...");
    auto id = TenantId.fromValue("XXX");
    writeln("TenantId: ", id);
    assert(id.value == "XXX");

    auto id2 = toTenantId("XXX");
    assert(id2.value == "XXX");

    assert(toTenantId(["XXX"])[0] == id);
    assert(toString([id])[0] == "XXX");

    assert(hasId([id], id));
    assert(hasId(["XXX"], id));
}