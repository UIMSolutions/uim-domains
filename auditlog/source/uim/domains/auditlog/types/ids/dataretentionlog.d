/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.auditlog.types.ids.dataretentionlog;

import uim.domains.auditlog;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
/// Strongly-typed idenDataRetentionLogIdtifier for a Data Retention Log aggregate root.
alias DataRetentionLogId = StringId!"DataRetentionLog";
mixin(stringIdFunctions("DataRetentionLogId"));
///
unittest {
    DataRetentionLogId id0;
    assert(!id0.idAssigned);

    auto id1 = DataRetentionLogId("abc");
    assert(id1.value == "abc");
    assert(id1.isAssigned);

    auto id2 = DataRetentionLogId("abc");
    assert(id2.value == "abc");
    assert(id2.isAssigned);

    id2.value("xyz");
    assert(id2.value == "xyz");

    assert(toDataRetentionLogId(["abc"])[0] == id1);
    assert(toString([id1])[0] == "abc");

    assert(hasId([id1], id1));
    assert(hasId(["abc"], id1));
}
