// SPDX-License-Identifier: Apache-2.0
// SPDX-FileCopyrightText: 2026 Ozan Nurettin Süel
module uim.domains.auditlog.types.ids.retentionpolicy;

import uim.domains.domain;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:
/// Strongly-typed identifier for a Data Retention Policy aggregate root.
alias RetentionPolicyId = StringId!"RetentionPolicy";
mixin(stringIdFunctions("RetentionPolicyId"));
///
unittest {
    mixin(testStringId("RetentionPolicyId"));
}
