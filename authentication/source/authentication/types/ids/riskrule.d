/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.authentication.types.ids.risk;

import uim.domains.authentication;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// Identifier of a risk-based authentication rule.
alias RiskRuleId = StringId!"RiskRule";
mixin(stringIdFunctions("RiskRuleId"));
///
unittest {
    auto id = RiskRuleId.fromValue("XXX");
    assert(id.value == "XXX");

    assert(toRiskRuleId(["XXX"])[0] == id);
    assert(toString([id])[0] == "XXX");

    assert(hasId([id], id));
    assert(hasId(["XXX"], id));
}