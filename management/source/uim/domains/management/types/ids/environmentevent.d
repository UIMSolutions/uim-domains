/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.management.types.ids.environmentevent;

import uim.domains.management;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
alias EnvironmentEventId = StringId!"EnvironmentEvent";
mixin(stringIdFunctions("EnvironmentEventId"));
///
unittest {
    EnvironmentEventId id0;
    assert(!id0.isAssigned);

    auto id1 = EnvironmentEventId("abc");
    assert(id1.value == "abc");
    assert(id1.isAssigned);

    auto id2 = EnvironmentEventId("abc");
    assert(id2.value == "abc");
    assert(id2.isAssigned);

    id2.value("xyz");
    assert(id2.value == "xyz");

    assert(toEnvironmentEventId(["abc"])[0] == id1);
    assert(toString([id1])[0] == "abc");

    assert(hasId([id1], id1));
    assert(hasId(["abc"], id1));
}
