/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Strongly typed identifiers of the connectivity aggregates.
/// (TenantId, SubAccountId and UserId come from uim-framework.)
module uim.domains.connectivity.types.ids;

import uim.domains.connectivity;
import uim.foundation.core.datatypes.identifiers.typed : StringId;

mixin(ShowModule!());

@safe:

/// A destination (named endpoint of a remote service).
alias DestinationId = StringId!"connectivity.Destination";
mixin(stringIdFunctions("DestinationId"));

/// A registered Cloud Connector (on-premise agent).
alias ConnectorId = StringId!"connectivity.Connector";
mixin(stringIdFunctions("ConnectorId"));

/// A service channel (tunnel) of a Cloud Connector.
alias ChannelId = StringId!"connectivity.Channel";
mixin(stringIdFunctions("ChannelId"));

/// An access control rule of a Cloud Connector.
alias AccessRuleId = StringId!"connectivity.AccessRule";
mixin(stringIdFunctions("AccessRuleId"));

/// A certificate of the tenant's certificate store.
alias CertificateId = StringId!"connectivity.Certificate";
mixin(stringIdFunctions("CertificateId"));

/// An entry of the connectivity event log.
alias LogEntryId = StringId!"connectivity.LogEntry";
mixin(stringIdFunctions("LogEntryId"));

unittest {
  auto id = DestinationId.fromValue("000123");
  assert(idToText(id) == "000123");
  assert(!DestinationId.init.isAssigned);
  static assert(!is(DestinationId == ConnectorId));
}
