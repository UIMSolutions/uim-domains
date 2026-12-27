// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.common.applications.id;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias ApplicationId = StringId!"ApplicationId";
mixin(stringIdFunctions("ApplicationId"));
///
unittest {
    mixin(testStringId("ApplicationId"));
}