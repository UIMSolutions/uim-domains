/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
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
