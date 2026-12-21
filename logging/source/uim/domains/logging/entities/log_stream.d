/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.entities.log_stream;

import uim.domains.logging.entities.base;
import uim.domains.logging.enumerations;
import uim.domains.logging.types;

@safe:

/// Named channel that log entries are routed into.
struct LogStream {
  mixin TenantScoped!LogStreamId;

  string name;
  string description;
  LogSourceType sourceType = LogSourceType.application;
  RetentionPolicyId retentionPolicyId;
  bool isActive = true;
}
