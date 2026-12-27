// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.common.globalaccounts.id;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// Represents a global account identifier.
alias GlobalAccountId = StringId!"GlobalAccount";
mixin(stringIdFunctions("GlobalAccountId"));
///
unittest {
    mixin(testStringId("GlobalAccountId"));
}