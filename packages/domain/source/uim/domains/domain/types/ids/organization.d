// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.domain.types.ids.organization;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias OrganizationId = StringId!"Organization";
mixin(stringIdFunctions("OrganizationId"));
///
unittest {
    writeln("Set OrganizationId...");
    auto id = OrganizationId("abc");
    writeln("OrganizationId: ", id);
    assert(id.value == "abc");

    auto id2 = toOrganizationId("abc");
    assert(id2.value == "abc");

    assert(toOrganizationId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}