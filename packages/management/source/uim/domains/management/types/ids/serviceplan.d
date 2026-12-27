// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.management.types.ids.serviceplan;

import uim.domains.management;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
alias ServicePlanId = StringId!"ServicePlan";
mixin(stringIdFunctions("ServicePlanId"));
///
unittest {
    mixin(testStringId("ServicePlanId"));
}