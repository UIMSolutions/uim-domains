/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.management.types.ids.environmentevent;

import uim.domains.management;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
alias EnvironmentEventId = StringId!"EnvironmentEvent";
mixin(stringIdFunctions("EnvironmentEventId"));
///
unittest {
    mixin(testStringId("EnvironmentEventId"));
}