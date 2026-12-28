// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.domain.types.ids.tenant;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias TenantId = StringId!"Tenant";
mixin(stringIdFunctions("TenantId"));
unittest {
    mixin(testStringId("TenantId"));
}

@safe unittest {
    import std.exception : assertThrown;
    import uim.foundation.core.datatypes.identifiers.typed : toStringId;
    string[] keys = ["000123", "A-42", "000123"];
    auto ids = toTenantId(keys);
    static assert(is(typeof(ids) == TenantId[]));
    assert(ids == toStringId!"Tenant"(keys));
    assert(toString(ids) == keys);
    assert(toTenantId("000123").value == "000123");
    assert(toTenantId(cast(string[]) null).length == 0);
    assertThrown(toTenantId(""));
    assertThrown(toTenantId(["valid", ""]));
}
