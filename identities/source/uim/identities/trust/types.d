/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*) 
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file. 
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.identities.trust.types;

import uim.identities.trust;

mixin(ShowModule!());

@safe:
// ---------------------------------------------------------------------------
// ID type aliases
// ---------------------------------------------------------------------------
struct OAuthClientId {
    mixin idMixin!OAuthClientId;
}
struct ScopeId {
    mixin idMixin!ScopeId;
}
struct RoleId {
    mixin idMixin!RoleId;
}
struct RoleCollectionId {
    mixin idMixin!RoleCollectionId;
}
struct UserAssignmentId {
    mixin idMixin!UserAssignmentId;
}
struct IdentityProviderId {
    mixin idMixin!IdentityProviderId;
}
