/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.monitoring.enumerations.security;

@safe:

/// Business roles of a monitoring user.
enum UserRole : string {
  /// read resources, metrics, checks, alerts and configuration
  viewer = "viewer",
  /// push metrics and health check results only (technical users, agents)
  agent = "agent",
  /// viewer + agent + manage resources, definitions, checks, rules, channels and alerts
  operator = "operator",
  /// everything incl. users and retention
  admin = "admin",
}

/// Authorization scopes carried in the JWT `scope` claim ("monitoring.<Scope>").
enum Scope : string {
  read = "Read",
  ingest = "Ingest",
  write = "Write",
  admin = "Admin",
}
