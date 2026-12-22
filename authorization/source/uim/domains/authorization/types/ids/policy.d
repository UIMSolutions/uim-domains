/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Typed identifiers (no accidental mix-up of policy and application ids).
module uim.domains.authorization.types.ids.policy;

import uim.domains.authorization;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias PolicyId = StringId!"uim.domains.authorization.Policy";
mixin(stringIdFunctions("PolicyId"));
///
unittest {
    auto id = PolicyId("abc");
    assert(id.value == "abc");

    auto id2 = PolicyId.fromValue("abc");
    assert(id2.value == "abc");

    assert(toPolicyId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}