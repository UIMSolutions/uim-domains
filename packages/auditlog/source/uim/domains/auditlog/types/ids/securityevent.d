// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.types.ids.securityevent;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
/// Strongly-typed identifier for a Security Event aggregate root.
alias SecurityEventId = StringId!"SecurityEvent";
mixin(stringIdFunctions("SecurityEventId"));
///
unittest {
    mixin(testStringId("SecurityEventId"));
}
