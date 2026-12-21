/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Typed identifiers and identifier rules. The service keeps its own id
/// template (a non-empty string value) instead of the typed identifiers of
/// uim-framework, which are being reworked upstream.
module uim.domains.events.types.ids;

import uim.domains.events;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

// ── the event mesh ──────────────────────────────────────────────────────────
struct BrokerServiceId { mixin IdTemplate!BrokerServiceId; }
struct EventQueueId { mixin IdTemplate!EventQueueId; }
struct TopicId { mixin IdTemplate!TopicId; }
struct EventSubscriptionId { mixin IdTemplate!EventSubscriptionId; }
struct EventMessageId { mixin IdTemplate!EventMessageId; }
struct EventSchemaId { mixin IdTemplate!EventSchemaId; }
struct EventApplicationId { mixin IdTemplate!EventApplicationId; }
struct MeshBridgeId { mixin IdTemplate!MeshBridgeId; }
/// A file of the file storage.
struct StoredFileId { mixin IdTemplate!StoredFileId; }
// ── tenants, identity and access management ─────────────────────────────────
/// The registry entry of a tenant (its value is the tenant id).
struct TenantEntryId { mixin IdTemplate!TenantEntryId; }
struct RoleId { mixin IdTemplate!RoleId; }
struct UserAccountId { mixin IdTemplate!UserAccountId; }
struct LogEntryId { mixin IdTemplate!LogEntryId; }

