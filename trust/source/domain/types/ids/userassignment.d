/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.trust.types.ids.userassignment;

import uim.domains.trust;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias UserAssignmentId = StringId!"UserAssignment";
mixin(stringIdFunctions("UserAssignmentId"));
///
unittest {
    auto id = UserAssignmentId.fromValue("abc");
    assert(id.value == "abc");

    assert(toUserAssignmentId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}
