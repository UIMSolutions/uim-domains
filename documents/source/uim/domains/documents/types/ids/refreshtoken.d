/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Typed identifiers (value objects).
///
/// Every id is a thin wrapper around a string. `toString` / `fromString`
/// make them serialize as plain JSON strings.
module uim.domains.documents.types.ids.refreshtoken;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
alias RefreshTokenId = StringId!"uim.domains.documents.RefreshToken";
mixin(stringIdFunctions("RefreshTokenId"));
///
unittest {
    RefreshTokenId id0;
    assert(!id0.isAssigned);

    auto id1 = RefreshTokenId("abc");
    assert(id1.value == "abc");
    assert(id1.isAssigned);

    auto id2 = RefreshTokenId("abc");
    assert(id2.value == "abc");
    assert(id2.isAssigned);

    id2.value("xyz");
    assert(id2.value == "xyz");

    assert(toRefreshTokenId(["abc"])[0] == id1);
    assert(toString([id1])[0] == "abc");

    assert(hasId([id1], id1));
    assert(hasId(["abc"], id1));
}
