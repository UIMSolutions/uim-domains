// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.types.ids.exportjob;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
/// Strongly-typed identifier for a Data Export Job aggregate root.
alias ExportJobId = StringId!"ExportJob";
mixin(stringIdFunctions("ExportJobId"));
///
unittest {
    mixin(testStringId("ExportJobId"));
}

