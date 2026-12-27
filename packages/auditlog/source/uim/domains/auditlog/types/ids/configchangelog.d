// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.types.ids.configchangelog;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
/// Strongly-typed identifier for a Config Change Log aggregate root. 
alias ConfigChangeLogId = StringId!"ConfigChangeLog";
mixin(stringIdFunctions("ConfigChangeLogId"));
///
unittest {
    mixin(testStringId("ConfigChangeLogId"));
}

