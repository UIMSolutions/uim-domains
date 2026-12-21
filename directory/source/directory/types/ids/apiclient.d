/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.directory.types.ids.apiclient;

import uim.domains.directory;

mixin(ShowModule!());
import uim.foundation.core.datatypes.identifiers.typed : StringId;

@safe:

/// Identifier of an API Client.
alias ApiClientId = StringId!"ApiClient";
mixin(stringIdFunctions("ApiClientId"));
///
unittest {
    auto id = ApiClientId.fromValue("XXX");
    assert(id.value == "XXX");

    assert(toApiClientId(["XXX"])[0] == id);
    assert(toString([id])[0] == "XXX");

    assert(hasId([id], id));
    assert(hasId(["XXX"], id));
}