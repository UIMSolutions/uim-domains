// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.types.ids.auditlog;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
/// Unique identifier type aliases for type safety.
alias AuditLogId = StringId!"AuditLog";
mixin(stringIdFunctions("AuditLogId"));
///
unittest {
    mixin(testStringId("AuditLogId"));
}

