/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.types.ids.alert;

import uim.domains.monitoring;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

@safe:

alias AlertId = StringId!"Alert";
mixin(stringIdFunctions("AlertId"));
///
unittest {
    auto id = AlertId("abc");
    assert(id.value == "abc");

    auto id2 = AlertId.fromValue("abc");
    assert(id2.value == "abc");

    assert(toAlertId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}