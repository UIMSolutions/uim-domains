/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.entities.monitored_resource;

import uim.domains.monitoring.entities.base;
import uim.domains.monitoring.enumerations;
import uim.domains.monitoring.types;

@safe:

/// An application, database system or service that is monitored.
struct MonitoredResource {
  mixin TenantScoped!MonitoredResourceId;

  string name;
  string description;
  ResourceType resourceType = ResourceType.customApplication;
  /// Lifecycle state reported by the platform or an agent.
  ResourceState state = ResourceState.unknown;
  /// Derived: worst status of the enabled health checks (maintained by the service).
  CheckStatus health = CheckStatus.unknown;
  long healthChangedAt;
  string url;
  string runtime;
  string region;
  string subaccount;
  int instanceCount = 1;
  string[] tags;
  /// Last metric or check result received for this resource (epoch millis).
  long lastSeenAt;
}
