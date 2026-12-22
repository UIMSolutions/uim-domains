/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.common.subaccounts.id;

import uim.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias SubAccountId = StringId!"SubAccount"; 
mixin(stringIdFunctions("SubAccountId"));
///
unittest {
    SubAccountId id0;
    assert(!id0.isAssigned);

    auto id1 = SubAccountId("abc");
    assert(id1.value == "abc");

    auto id2 = SubAccountId("abc");
    assert(id2.value == "abc");

    id2.value("xyz");
    assert(id2.value == "xyz");

    assert(toSubAccountId(["abc"])[0] == id1);
    assert(toString([id1])[0] == "abc");

    assert(hasId([id], id1));
    assert(hasId(["abc"], id1));
}