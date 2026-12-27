// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.trust.types.ids.role;

import uim.domains.trust;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias RoleId = StringId!"uim.domains.trust.Role";
mixin(stringIdFunctions("RoleId"));
///
unittest {
    auto id = RoleId("abc");
    assert(id.value == "abc");

    assert(toRoleId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}