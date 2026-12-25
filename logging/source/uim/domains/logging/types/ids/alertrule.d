/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.types.ids.alertrule;

public import uim.domain : TenantId, UserId;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

@safe:

alias AlertRuleId = StringId!"AlertRule";
mixin(stringIdFunctions("AlertRuleId"));
unittest {
    mixin(testStringId("AlertRuleId"));
}
