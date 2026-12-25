// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.common.subaccounts.id;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias SubaccountId = StringId!"Subaccount"; 
mixin(stringIdFunctions("SubaccountId"));
///
unittest {
    mixin(testStringId("SubaccountId"));
}