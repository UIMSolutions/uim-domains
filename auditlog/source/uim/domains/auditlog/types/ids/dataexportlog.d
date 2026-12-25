// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.types.ids.dataexportlog;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
/// Strongly-typed identifier for a Data Export Log aggregate root.
alias DataExportLogId = StringId!"DataExportLog";
mixin(stringIdFunctions("DataExportLogId"));
///
unittest {
    mixin(testStringId("DataExportLogId"));
}
