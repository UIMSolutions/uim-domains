// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.domain.types.ids.servicebinding;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias ServiceBindingId = StringId!"ServiceBinding";
mixin(stringIdFunctions("ServiceBindingId"));
///
unittest {
    writeln("Set ServiceBindingId...");
    auto id = ServiceBindingId("abc");
    writeln("ServiceBindingId: ", id);
    assert(id.value == "abc");

    auto id2 = toServiceBindingId("abc");
    assert(id2.value == "abc");

    assert(toServiceBindingId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}