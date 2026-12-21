/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.directory.types.ids.directoryuser;

import uim.domains.directory;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// Identifier of a user DirectoryUser.
alias DirectoryUserId = StringId!"DirectoryUser";
mixin(stringIdFunctions("DirectoryUserId"));
///
unittest {
    auto id = DirectoryUserId.fromValue("abc");
    assert(id.value == "abc");

    assert(toDirectoryUserId(["abc"])[0] == id);
    assert(toString([id])[0] == "abc");

    assert(hasId([id], id));
    assert(hasId(["abc"], id));
}