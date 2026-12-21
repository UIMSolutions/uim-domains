/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.identities.authentication.types.ids.policyassignment;

import uim.identities.authentication;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// A unique identifier for a PolicyAssignment entity.
alias PolicyAssignmentId = StringId!"PolicyAssignment";
mixin(stringIdFunctions("PolicyAssignmentId"));
///
unittest {
    auto id = PolicyAssignmentId("XXX");
    assert(id.value == "XXX");

    assert(toPolicyAssignmentId(["XXX"])[0] == id);
    assert(toString([id])[0] == "XXX");

    assert(hasId([id], id));
    assert(hasId(["XXX"], id));
}