/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.enumerations.security;

@safe:

/// Business roles of a logging user.
enum UserRole : string {
  /// read logs, traces, alerts, dashboards
  viewer = "viewer",
  /// ingest logs and spans only (technical users, log shippers)
  ingestor = "ingestor",
  /// viewer + ingest + manage streams, dashboards, alerts, rules, pipelines
  operator = "operator",
  /// everything incl. users and retention
  admin = "admin",
}

/// Authorization scopes carried in the JWT `scope` claim ("logging.<Scope>").
enum Scope : string {
  read = "Read",
  ingest = "Ingest",
  write = "Write",
  admin = "Admin",
}
