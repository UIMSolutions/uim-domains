/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.enumerations.resources;

@safe:

/// Kind of monitored resource.
enum ResourceType : string {
  javaApplication = "javaApplication",
  html5Application = "html5Application",
  hanaXsApplication = "hanaXsApplication",
  nodeApplication = "nodeApplication",
  databaseSystem = "databaseSystem",
  service = "service",
  customApplication = "customApplication",
}

/// Lifecycle state as reported by the platform / agent.
enum ResourceState : string {
  unknown = "unknown",
  started = "started",
  stopped = "stopped",
  error = "error",
}
