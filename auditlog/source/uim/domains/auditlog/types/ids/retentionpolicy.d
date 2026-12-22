/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.auditlog.types.ids.retentionpolicy;

import uim.domains.auditlog;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
/// Strongly-typed identifier for a Data Retention Policy aggregate root.
alias RetentionPolicyId = StringId!"RetentionPolicy";
mixin(stringIdFunctions("RetentionPolicyId"));
///
unittest {
    RetentionPolicyId id0;
    assert(!id0.idAssigned);

    auto id1 = RetentionPolicyId("abc");
    assert(id1.value == "abc");
    assert(id1.isAssigned);

    auto id2 = RetentionPolicyId("abc");
    assert(id2.value == "abc");
    assert(id2.isAssigned);

    id2.value("xyz");
    assert(id2.value == "xyz");

    assert(toRetentionPolicyId(["abc"])[0] == id1);
    assert(toString([id1])[0] == "abc");

    assert(hasId([id1], id1));
    assert(hasId(["abc"], id1));
}
