/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.trust.types.ids.scope_;

import uim.domains.trust;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
alias ScopeId = StringId!"Scope";
mixin(stringIdFunctions("ScopeId"));
///
unittest {
    auto id = ScopeId.fromValue("abc");
    assert(id.value == "abc");

    assert(toScopeId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}

