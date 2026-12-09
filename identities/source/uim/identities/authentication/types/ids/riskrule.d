/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Strongly-typed identifiers. TenantId, UserId and ApplicationId come from the
/// platform base types.
module uim.identities.authentication.types.ids.risk;

import uim.identities.authentication;

mixin(ShowModule!());

@safe:

/// Identifier of a risk-based authentication rule.
struct RiskRuleId {
  mixin IdMixin!RiskRuleId;
}
