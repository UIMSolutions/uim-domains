// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.types.ids.datachangelog;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
/// Strongly-typed identifier for a Data Change Log aggregate root.
alias DataChangeLogId = StringId!"DataChangeLog";
mixin(stringIdFunctions("DataChangeLogId"));
///
unittest {
    mixin(testStringId("DataChangeLogId"));
}
