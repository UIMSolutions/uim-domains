/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Strongly typed identifiers of the connectivity aggregates.
/// (TenantId, SubaccountId and UserId come from uim-framework.)
module uim.domains.connectivity.types.ids.certificate;

import uim.domains.connectivity;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// A certificate of the tenant's certificate store.
alias CertificateId = StringId!"Certificate";
mixin(stringIdFunctions("CertificateId"));
///
unittest {
    mixin(testStringId("CertificateId"));
}
