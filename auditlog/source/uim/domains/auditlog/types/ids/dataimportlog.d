// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.types.ids.dataimportlog;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
/// Strongly-typed identifier for a Data Import Log aggregate root.
alias DataImportLogId = StringId!"DataImportLog";
mixin(stringIdFunctions("DataImportLogId"));
///
unittest {
    mixin(testStringId("DataImportLogId"));
}
