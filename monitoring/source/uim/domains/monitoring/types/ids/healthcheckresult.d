/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.types.ids.healthcheckresult;

import uim.domains.monitoring;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

@safe:

alias HealthCheckResultId = StringId!"HealthCheckResult";
mixin(stringIdFunctions("HealthCheckResultId"));
///
unittest {
    auto id = HealthCheckResultId("abc");
    assert(id.value == "abc");

    auto id2 = HealthCheckResultId.fromValue("abc");
    assert(id2.value == "abc");

    assert(toHealthCheckResultId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}