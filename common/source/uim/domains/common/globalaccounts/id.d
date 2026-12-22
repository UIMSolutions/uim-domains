/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.common.globalaccounts.id;

import uim.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// Represents a global account identifier.
alias GlobalAccountId = StringId!"GlobalAccount";
mixin(stringIdFunctions("GlobalAccountId"));
///
unittest {
    GlobalAccountId id0;
    assert(!id0.isAssigned);

    auto id1 = GlobalAccountId("abc");
    assert(id1.value == "abc");

    auto id2 = GlobalAccountId("abc");
    assert(id2.value == "abc");

    id2.value("xyz");
    assert(id2.value == "xyz");

    assert(toGlobalAccountId(["abc"])[0] == id1);
    assert(toString([id1])[0] == "abc");

    assert(hasId([id1], id1));
    assert(!hasId([id2], id1));
    assert(hasId(["abc"], id1));

}