/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.identities.trust.types.ids.identityprovider;

import uim.identities.trust;

mixin(ShowModule!());

@safe:

struct IdentityProviderId {
    mixin IdMixin!IdentityProviderId;
}
