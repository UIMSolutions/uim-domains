/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.authorization.types.ids.decisionrecord;

import uim.domains.authorization;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// Identifier of an authorization policy.
alias DecisionRecordId = StringId!"DecisionRecord";
mixin(stringIdFunctions("DecisionRecordId"));
///
unittest {
    mixin(testStringId("DecisionRecordId"));
}