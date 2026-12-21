/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domain.types.ids.user;

import uim.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// Represents a user identifier.
alias UserId = StringId!"User";
mixin(stringIdFunctions("UserId"));
///
unittest {
    auto id = toUserId("XXX");
    assert(id.value == "XXX");

    assert(toUserId(["XXX"])[0] == id);
    assert(toString([id])[0] == "XXX");

    assert(hasId([id], id));
    assert(hasId(["XXX"], id));
}