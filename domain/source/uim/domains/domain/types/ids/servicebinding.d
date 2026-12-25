/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.domain.types.ids.servicebinding;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias ServiceBindingId = StringId!"ServiceBinding";
mixin(stringIdFunctions("ServiceBindingId"));
///
unittest {
    writeln("Set ServiceBindingId...");
    auto id = ServiceBindingId("abc");
    writeln("ServiceBindingId: ", id);
    assert(id.value == "abc");

    auto id2 = toServiceBindingId("abc");
    assert(id2.value == "abc");

    assert(toServiceBindingId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}