/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Strongly typed identifiers of the Identity Directory aggregates.
/// (TenantId and UserId — the acting user — come from uim-framework.)
module uim.identities.directory.domain.types.ids;

import uim.identities.directory;

mixin(ShowModule!());

@safe:

struct DirectoryUserId { mixin(idMixin); }
struct GroupId { mixin(idMixin); }
struct SchemaId { mixin(idMixin); }
struct PasswordPolicyId { mixin(idMixin); }
struct ApiClientId { mixin(idMixin); }
struct AuditEventId { mixin(idMixin); }
