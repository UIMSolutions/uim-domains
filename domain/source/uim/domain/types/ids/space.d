/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domain.types.ids.space;

import uim.domain;

mixin(ShowModule!());

@safe:
struct SpaceId {
    mixin IdTemplate!SpaceId;
}
SpaceId[] toSpaceId(string[] ids)
    => ids.map!SpaceId.array;

string[] toString(SpaceId[] ids)
    => ids.map!"a.value".array;

