/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.authentication.types.ids.session;

import uim.domains.authentication;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:


/// Identifier of an authenticated session.
alias SessionId = StringId!"Session";
mixin(stringIdFunctions("SessionId"));
///
unittest {
    auto id = SessionId.fromValue("abc");
    assert(id.value == "abc");

    assert(toSessionId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}