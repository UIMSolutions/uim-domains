/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Typed identifiers (no accidental mix-up of policy and application ids).
module uim.domains.authorization.types.ids.managedapplication;

import uim.domains.authorization;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias ManagedApplicationId = StringId!"ManagedApplication";
mixin(stringIdFunctions("ManagedApplicationId"));
///
unittest {
    auto id = ManagedApplicationId.fromValue("abc");
    assert(id.value == "abc");

    auto id2 = ManagedApplicationId.fromValue("abc");
    assert(id2.value == "abc");

    assert(toManagedApplicationId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}