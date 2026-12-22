/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.directory.types.ids.group;

import uim.domains.directory;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias GroupId = StringId!"uim.domains.directory.Group";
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
