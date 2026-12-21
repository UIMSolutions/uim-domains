/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.authorization.types.ids.policyassignment;

import uim.domains.authorization;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// A unique identifier for a PolicyAssignment entity.
alias PolicyAssignmentId = StringId!"PolicyAssignment";
mixin(stringIdFunctions("PolicyAssignmentId"));
///
unittest {
    auto id = PolicyAssignmentId.fromValue("abc");
    assert(id.value == "abc");

    assert(toPolicyAssignmentId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}