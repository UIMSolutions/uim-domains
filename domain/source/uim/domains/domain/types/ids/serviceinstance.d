// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.domain.types.ids.serviceinstance;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias ServiceInstanceId = StringId!"ServiceInstance";
mixin(stringIdFunctions("ServiceInstanceId"));
unittest {
    mixin(testStringId("ServiceInstanceId"));
}