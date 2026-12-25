// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.trust.types.ids.userassignment;

import uim.domains.trust;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias UserAssignmentId = StringId!"UserAssignment";
mixin(stringIdFunctions("UserAssignmentId"));
///
unittest {
    auto id = UserAssignmentId("abc");
    assert(id.value == "abc");

    assert(toUserAssignmentId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}
