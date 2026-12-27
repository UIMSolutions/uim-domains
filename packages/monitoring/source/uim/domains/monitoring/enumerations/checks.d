/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.enumerations.checks;

@safe:

/// Type of health check. `availability` and `customHttp` are probed actively
/// by the service (HTTP); all other types are push-only (an agent reports results).
enum CheckType : string {
  availability = "availability",
  customHttp = "customHttp",
  jmx = "jmx",
  process = "process",
  database = "database",
  certificate = "certificate",
}

/// Result of a health check; also the derived health of a resource.
/// Order of the members = severity (used by `worst`).
enum CheckStatus : string {
  ok = "ok",
  unknown = "unknown",
  warning = "warning",
  critical = "critical",
  disabled = "disabled",
}

/// Who produced a health check result.
enum ResultOrigin : string {
  probe = "probe",
  agent = "agent",
}
