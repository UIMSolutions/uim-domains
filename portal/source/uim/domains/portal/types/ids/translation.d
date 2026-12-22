/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.portal.types.ids.translation;

import uim.domains.portal;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

alias TranslationId  = StringId!"Translation";
mixin(stringIdFunctions("TranslationId"));
///
unittest {
    TranslationId id0;
    assert(!id0.isAssigned);

    auto id1 = TranslationId("abc");
    assert(id1.value == "abc");
    assert(id1.isAssigned);

    auto id2 = TranslationId("abc");
    assert(id2.value == "abc");
    assert(id2.isAssigned);

    id2.value("xyz");
    assert(id2.value == "xyz");

    assert(toTranslationId(["abc"])[0] == id1);
    assert(toString([id1])[0] == "abc");

    assert(hasId([id1], id1));
    assert(hasId(["abc"], id1));
}
