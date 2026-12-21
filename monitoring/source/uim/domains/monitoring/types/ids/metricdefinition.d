/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.types.ids.metricdefinition;

import uim.domains.monitoring;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

@safe:

alias MetricDefinitionId = StringId!"MetricDefinition";
mixin(stringIdFunctions("MetricDefinitionId"));
///
unittest {
    auto id = MetricDefinitionId("abc");
    assert(id.value == "abc");

    auto id2 = MetricDefinitionId.fromValue("abc");
    assert(id2.value == "abc");

    assert(toMetricDefinitionId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}