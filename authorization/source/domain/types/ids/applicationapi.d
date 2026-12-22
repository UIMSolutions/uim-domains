/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Typed identifiers (no accidental mix-up of policy and application ids).
module uim.domains.authorization.types.ids.applicationapi;

import uim.domains.authorization;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias ApplicationApiId = StringId!"ApplicationApi";
mixin(stringIdFunctions("ApplicationApiId"));
///
unittest {
    auto id = ApplicationApiId.fromValue("abc");
    assert(id.value == "abc");

    auto id2 = ApplicationApiId.fromValue("abc");
    assert(id2.value == "abc");

    assert(toApplicationApiId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}