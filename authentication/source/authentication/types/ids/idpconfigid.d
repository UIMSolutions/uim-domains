/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Strongly-typed identifiers. TenantId, UserId and ApplicationId come from the
/// platform base types.
module uim.domains.authentication.types.ids.idpconfigid;

import uim.domains.authentication;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// Identifier of a corporate / external identity provider configuration.
alias IdpConfigId = StringId!"IdpConfig";
mixin(stringIdFunctions("IdpConfigId"));

///
unittest {
    auto id = IdpConfigId.fromValue("XXX");
    assert(id.value == "XXX");

    assert(toIdpConfigId(["XXX"])[0] == id);
    assert(toString([id])[0] == "XXX");

    assert(hasId([id], id));
    assert(hasId(["XXX"], id));
}