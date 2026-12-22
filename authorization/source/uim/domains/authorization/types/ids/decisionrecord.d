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
    auto id = DecisionRecordId.fromValue("abc");
    assert(id.value == "abc");

    auto id2 = DecisionRecordId.fromValue("abc");
    assert(id2.value == "abc");

    assert(toDecisionRecordId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}