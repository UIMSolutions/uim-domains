// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.types.ids.importjob;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
/// Strongly-typed identifier for a Data Import Job aggregate root.
alias ImportJobId = StringId!"ImportJob";
mixin(stringIdFunctions("ImportJobId"));
///
unittest {
    mixin(testStringId("ImportJobId"));
}
