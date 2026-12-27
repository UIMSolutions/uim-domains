/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.management.services.entitlement_evaluator;

import uim.domains.management;

mixin(ShowModule!());

@safe:

/// Result of quota validation.
struct QuotaValidation {
  bool valid;
  string reason;
}

/// Domain service: evaluates entitlement quota constraints against the
/// maximum quota of a service plan.
class EntitlementEvaluator {
  /// Check quota arithmetic without overflow. Zero maxAvailable means no limit.
  QuotaValidation validateQuotaAssignment(int requestedQuota, int currentlyAssigned, int maxAvailable, bool unlimited) const {
    return checkQuota(requestedQuota, currentlyAssigned, maxAvailable, unlimited);
  }

  private static QuotaValidation checkQuota(int requestedQuota, long currentlyAssigned, int maxAvailable, bool unlimited) {
    if (currentlyAssigned < 0 || maxAvailable < 0 || requestedQuota < 0)
      return QuotaValidation(false, "Quota values must not be negative");
    if (unlimited)
      return QuotaValidation(maxAvailable == 0, maxAvailable == 0 ? "" : "Limited plan cannot grant unlimited quota");
    if (requestedQuota == 0)
      return QuotaValidation(false, "Requested quota must be greater than zero");
    // Subtract from a widened limit instead of adding potentially overflowing values.
    if (maxAvailable > 0 && requestedQuota > cast(long) maxAvailable - currentlyAssigned)
      return QuotaValidation(false, "Insufficient quota");
    return QuotaValidation(true, "");
  }

  /// Legacy entry point: caller supplies the complete, prefiltered quota pool.
  /// "except" is excluded only when it is an assigned identifier.
  QuotaValidation validate(const ServicePlan plan, const Entitlement[] existing, int requestedQuota,
      bool unlimited, EntitlementId except = EntitlementId.init) const {
    if (!plan.provisionable)
      return QuotaValidation(false, "Service plan is not provisionable");
    if (plan.status != ServicePlanStatus.active)
      return QuotaValidation(false, "Service plan is not active");
    long sum;
    auto collected = collectQuota(existing, except, plan.maxQuota > 0, sum);
    if (!collected.valid)
      return collected;
    return checkQuota(requestedQuota, sum, plan.maxQuota, unlimited);
  }

  /// Strict account-level quota pool. Reject mixed or incomplete identities
  /// instead of silently excluding them. Callers must provide an authorized,
  /// complete snapshot of the account's entitlements for this plan.
  QuotaValidation validateScoped(TenantId tenant, GlobalAccountId account, const ServicePlan plan,
      const Entitlement[] existing, int requestedQuota, bool unlimited,
      EntitlementId except = EntitlementId.init) const {
    if (!tenant.isAssigned || !account.isAssigned || !plan.id.isAssigned ||
        !plan.tenantId.isAssigned || plan.tenantId != tenant)
      return QuotaValidation(false, "Tenant, account and service plan are required");
    bool[string] seen;
    bool foundException = !except.isAssigned;
    foreach (ref entitlement; existing) {
      if (!entitlement.tenantId.isAssigned || entitlement.tenantId != tenant ||
          !entitlement.globalAccountId.isAssigned || entitlement.globalAccountId != account ||
          !entitlement.servicePlanId.isAssigned || entitlement.servicePlanId != plan.id ||
          !entitlement.id.isAssigned)
        return QuotaValidation(false, "Entitlement is outside the quota pool or has no identifier");
      auto key = entitlement.id.value;
      if ((key in seen) !is null)
        return QuotaValidation(false, "Duplicate entitlement identifier");
      seen[key] = true;
      if (except.isAssigned && entitlement.id == except)
        foundException = true;
    }
    if (!foundException)
      return QuotaValidation(false, "Reassignment identifier is not present in the quota pool");
    return validate(plan, existing, requestedQuota, unlimited, except);
  }

  private static QuotaValidation collectQuota(const Entitlement[] existing, EntitlementId except,
      bool limited, out long sum) {
    foreach (ref e; existing) {
      if (!e.consumesQuota || (except.isAssigned && e.id == except))
        continue;
      if (e.quotaAssigned < 0)
        return QuotaValidation(false, "Existing assigned quota must not be negative");
      if (e.unlimited) {
        if (limited)
          return QuotaValidation(false, "Existing unlimited entitlement conflicts with a limited plan");
        continue;
      }
      if (sum > long.max - e.quotaAssigned)
        return QuotaValidation(false, "Assigned quota exceeds supported range");
      sum += e.quotaAssigned;
    }
    return QuotaValidation(true, "");
  }

  /// Preserve the existing int API. Reject invalid or unrepresentable totals.
  int assignedQuota(const Entitlement[] existing, EntitlementId except = EntitlementId.init) const {
    long sum;
    auto collected = collectQuota(existing, except, false, sum);
    if (!collected.valid)
      throw new ManagementException(collected.reason, ResultCode.invalid);
    if (sum > int.max)
      throw new LimitExceeded("Assigned quota exceeds the int range");
    return cast(int) sum;
  }

  /// Calculate nonnegative remaining quota. Negative input is invalid.
  int calculateRemaining(int assigned, int used) const {
    if (assigned < 0 || used < 0)
      throw new ManagementException("Quota values must not be negative", ResultCode.invalid);
    return assigned > used ? assigned - used : 0;
  }

  /// Check if an entitlement has exceeded its quota.
  bool isOverQuota(const Entitlement ent) const {
    return ent.isOverQuota;
  }
}

///
unittest {
  mixin(ShowTest!("EntitlementEvaluator"));

  auto ev = new EntitlementEvaluator();
  auto plan = ServicePlan(TenantId("t"));
  plan.serviceName = "hana-cloud";
  plan.planName = "hana";
  plan.maxQuota = 10;

  auto e1 = Entitlement(TenantId("t"));
  e1.id = EntitlementId.fromValue("e1");
  e1.quotaAssigned = 6;
  auto revoked = Entitlement(TenantId("t"));
  revoked.quotaAssigned = 100;
  revoked.status = EntitlementStatus.revoked;

  assert(ev.validate(plan, [e1, revoked], 4, false).valid);
  assert(!ev.validate(plan, [e1, revoked], 5, false).valid);
  assert(ev.validate(plan, [e1], 10, false, e1.id).valid); // re-assign e1 itself
  assert(!ev.validate(plan, [], 1, true).valid); // limited plan cannot be unlimited

  plan.maxQuota = 0;
  assert(ev.validate(plan, [e1], 1000, false).valid);
  assert(!ev.validateQuotaAssignment(0, 0, 0, false).valid);

  import std.exception : assertThrown;
  auto unnamed = e1;
  unnamed.id = EntitlementId.init;
  assert(ev.assignedQuota([unnamed]) == 6);
  plan.maxQuota = 10;
  assert(!ev.validate(plan, [unnamed], 5, false).valid);
  assert(!ev.validateQuotaAssignment(int.max, int.max, int.max, false).valid);
  assert(!ev.validateQuotaAssignment(1, -1, 10, false).valid);
  assert(!ev.validateQuotaAssignment(1, 0, -1, false).valid);
  assert(!ev.validateQuotaAssignment(0, 0, 10, true).valid);
  auto huge = e1;
  huge.quotaAssigned = int.max;
  assert(!ev.validate(plan, [huge, e1], 1, false).valid);
  assertThrown!LimitExceeded(ev.assignedQuota([huge, e1]));
  auto negative = e1;
  negative.quotaAssigned = -1;
  assert(!ev.validate(plan, [negative], 1, false).valid);
  assertThrown!ManagementException(ev.assignedQuota([negative]));
  assertThrown!ManagementException(ev.calculateRemaining(1, -1));
  assert(ev.calculateRemaining(1, int.max) == 0);
  auto infinite = e1;
  infinite.unlimited = true;
  assert(!ev.validate(plan, [infinite], 1, false).valid);
  assert(ev.validate(plan, [infinite], 1, false, infinite.id).valid);

  auto tenant = TenantId.fromValue("t");
  auto account = GlobalAccountId.fromValue("account");
  plan.id = ServicePlanId.fromValue("plan");
  e1.globalAccountId = account;
  e1.servicePlanId = plan.id;
  assert(ev.validateScoped(tenant, account, plan, [e1], 4, false).valid);
  assert(!ev.validateScoped(tenant, account, plan, [e1], 5, false).valid);
  assert(ev.validateScoped(tenant, account, plan, [e1], 10, false, e1.id).valid);
  assert(!ev.validateScoped(tenant, account, plan, [e1], 1, false, EntitlementId.fromValue("missing")).valid);
  assert(!ev.validateScoped(tenant, account, plan, [e1, e1], 1, false).valid);
  auto foreign = e1;
  foreign.tenantId = TenantId.fromValue("other");
  assert(!ev.validateScoped(tenant, account, plan, [foreign], 1, false).valid);
  foreign = e1;
  foreign.globalAccountId = GlobalAccountId.fromValue("other");
  assert(!ev.validateScoped(tenant, account, plan, [foreign], 1, false).valid);
  foreign = e1;
  foreign.servicePlanId = ServicePlanId.fromValue("other");
  assert(!ev.validateScoped(tenant, account, plan, [foreign], 1, false).valid);
  foreign = e1;
  foreign.id = EntitlementId.init;
  assert(!ev.validateScoped(tenant, account, plan, [foreign], 1, false).valid);
  assert(!ev.validateScoped(TenantId.init, account, plan, [], 1, false).valid);
}
