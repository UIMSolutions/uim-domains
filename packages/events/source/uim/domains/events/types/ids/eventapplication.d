/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.events.types.ids.eventapplication;

import uim.domains.events;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias EventApplicationId = StringId!"EventApplication";
mixin(stringIdFunctions("EventApplicationId"));
///
unittest {
    auto id = EventApplicationId("abc");
    assert(id.value == "abc");

    auto id2 = EventApplicationId("abc");
    assert(id2.value == "abc");

    assert(toEventApplicationId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}