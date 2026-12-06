/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Strongly typed identifiers of the Identity Directory aggregates.
/// (TenantId and UserId — the acting user — come from uim-framework.)
module uim.identities.directory.types.ids;

import uim.identities.directory;

mixin(ShowModule!());

@safe:

struct DirectoryUserId {
    mixin idMixin!DirectoryUserId;
}

struct GroupId {
    mixin idMixin!GroupId;
}

struct SchemaId {
    mixin idMixin!SchemaId;
}

struct PasswordPolicyId {
    mixin idMixin!PasswordPolicyId;
}

struct ApiClientId {
    mixin idMixin!ApiClientId;
}

struct AuditEventId {
    mixin idMixin!AuditEventId;
}
