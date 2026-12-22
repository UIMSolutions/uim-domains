/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Strongly-typed identifiers. TenantId, UserId and ApplicationId come from the
/// platform base types.
module uim.domains.authentication.types.ids.policy;

import uim.domains.authentication;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// Identifier of an authorization policy.
alias PolicyId = StringId!"uim.domains.authentication.Policy";
mixin(stringIdFunctions("PolicyId"));
///
unittest {
    auto id = PolicyId("abc");
    assert(id.value == "abc");

    assert(toPolicyId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}