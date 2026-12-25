// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.types.ids.auditconfig;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
alias AuditConfigId = StringId!"AuditConfig";
mixin(stringIdFunctions("AuditConfigId"));
///
unittest {
    mixin(testStringId("AuditConfigId"));
}
