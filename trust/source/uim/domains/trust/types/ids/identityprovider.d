// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.trust.types.ids.identityprovider;

import uim.domains.trust;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias IdentityProviderId = StringId!"IdentityProvider";
mixin(stringIdFunctions("IdentityProviderId"));
///
unittest {
    auto id = IdentityProviderId("abc");
    assert(id.value == "abc");

    assert(toIdentityProviderId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}