/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.authentication.types.ids.group;

import uim.domains.authentication;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// Identifier of a user group.
alias GroupId = StringId!"uim.domains.authentication.Group";
mixin(stringIdFunctions("GroupId"));
///
unittest {
    auto id = GroupId("abc");
    assert(id.value == "abc");

    auto id2 = GroupId.fromValue("abc");
    assert(id2.value == "abc");

    assert(toGroupId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}