/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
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

