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
    mixin IdMixin!OAuthClientId;
}
struct ScopeId {
    mixin IdMixin!ScopeId;
}
struct RoleId {
    mixin IdMixin!RoleId;
}
struct RoleCollectionId {
    mixin IdMixin!RoleCollectionId;
}
struct UserAssignmentId {
    mixin IdMixin!UserAssignmentId;
}
struct IdentityProviderId {
    mixin IdMixin!IdentityProviderId;
}
