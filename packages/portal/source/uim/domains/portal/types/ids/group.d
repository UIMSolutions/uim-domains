// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.portal.types.ids.group;

import uim.domains.portal;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
alias GroupId  = StringId!"uim.domains.portal.Group";
mixin(stringIdFunctions("GroupId"));
///
unittest {
    GroupId id0;
    assert(!id0.isAssigned);

    auto id1 = GroupId("abc");
    assert(id1.value == "abc");
    assert(id1.isAssigned);

    auto id2 = GroupId("abc");
    assert(id2.value == "abc");
    assert(id2.isAssigned);

    id2.value("xyz");
    assert(id2.value == "xyz");

    assert(toGroupId(["abc"])[0] == id1);
    assert(toString([id1])[0] == "abc");

    assert(hasId([id1], id1));
    assert(hasId(["abc"], id1));
}
