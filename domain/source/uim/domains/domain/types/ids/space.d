// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.domain.types.ids.space;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
alias SpaceId = StringId!"Space";
mixin(stringIdFunctions("SpaceId"));
///
unittest {
    mixin(testStringId("SpaceId"));
}