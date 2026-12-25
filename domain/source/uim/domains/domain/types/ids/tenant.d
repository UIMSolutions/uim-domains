// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.domain.types.ids.tenant;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias TenantId = StringId!"Tenant";
mixin(stringIdFunctions("TenantId"));
unittest {
    mixin(testStringId("TenantId"));
}
