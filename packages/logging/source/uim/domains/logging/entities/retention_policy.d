/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.logging.entities.retention_policy;

import uim.domains.logging.entities.base;
import uim.domains.logging.enumerations;
import uim.domains.logging.types;
import uim.domains.domain.types.ids.tenant;
import uim.domains.domain.types.ids.user;

@safe:

/// How long data is kept before the retention worker purges it.
struct RetentionPolicy {
  mixin TenantScoped!RetentionPolicyId;

  string name;
  string description;
  DataType dataType = DataType.all;
  int retentionDays = 30;
  bool isDefault;
  bool isActive = true;
}
