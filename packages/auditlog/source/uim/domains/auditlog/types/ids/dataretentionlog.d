// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.types.ids.dataretentionlog;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
/// Strongly-typed idenDataRetentionLogIdtifier for a Data Retention Log aggregate root.
alias DataRetentionLogId = StringId!"DataRetentionLog";
mixin(stringIdFunctions("DataRetentionLogId"));
///
unittest {
    mixin(testStringId("DataRetentionLogId"));
}
