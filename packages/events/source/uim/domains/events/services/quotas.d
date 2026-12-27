/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// Quotas of the tenant plans (multi tenancy). 0 means unlimited.
module uim.domains.events.services.quotas;

import uim.domains.events;

mixin(ShowModule!());

@safe:

struct TenantQuota {
  long brokers;
  long queues;
  long messagesPerDay; /// messages published in the last 24 hours
  long users;

  /// Would one more exceed the limit (0 = unlimited)?
  static bool exceeded(long limit, long used) pure {
    return limit > 0 && used >= limit;
  }

  /// Usage of at least 80 % of a limit.
  static bool nearlyExhausted(long limit, long used) pure {
    return limit > 0 && used * 5 >= limit * 4;
  }
}

/// The default quotas of a plan.
TenantQuota planQuota(TenantPlan plan) pure {
  final switch (plan) {
  case TenantPlan.free:
    return TenantQuota(1, 10, 1000, 5);
  case TenantPlan.standard:
    return TenantQuota(5, 500, 100_000, 100);
  case TenantPlan.enterprise:
    return TenantQuota(0, 0, 0, 0);
  }
}

///
unittest {
  assert(planQuota(TenantPlan.free).queues == 10 && planQuota(TenantPlan.enterprise).brokers == 0);
  assert(TenantQuota.exceeded(3, 3) && !TenantQuota.exceeded(3, 2) && !TenantQuota.exceeded(0, 1000));
  assert(TenantQuota.nearlyExhausted(10, 8) && !TenantQuota.nearlyExhausted(10, 7));
}
