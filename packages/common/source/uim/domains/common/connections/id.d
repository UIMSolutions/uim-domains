// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.common.connections.id;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias ConnectionId = StringId!"Connection";
mixin(stringIdFunctions("ConnectionId"));
///
unittest {
    mixin(testStringId("ConnectionId"));
}