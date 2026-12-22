// SPDX-License-Identifier: Apache-2.0
module uim.domains.management.services.service_instance_quota;

import uim.domains.management;
import uim.foundation.core.validation : ValidationResult;
import std.conv : to;

/// Opt-in reconciliation for an instance-managed plan. Supply the complete
/// authorized account/plan candidate, including every subaccount's instances.
/// A subaccount's quotaUsed is exactly its live instance reservation total.
/// Root/directory local usage remains independent. This function is pure
/// validation: the application persists instances and quota changes atomically.
ValidationResult validateServiceInstanceQuota(TenantId tenant, const ref GlobalAccount account,
    const ServicePlan plan, const AccountDirectory[] directories,
    const Subaccount[] subaccounts, const Entitlement[] entitlements,
    const Environment[] environments, const ServiceInstance[] instances) @safe {
  auto result = validateHierarchicalQuota(tenant, account, plan, directories, subaccounts, entitlements);
  if (!result.isValid) return result;

  bool[string] subaccountIds;
  foreach (ref subaccount; subaccounts)
    subaccountIds[idToText(subaccount.id)] = true;

  const(Environment)[][string] environmentsByScope;
  bool[string] environmentIds;
  foreach (i, ref env; environments) {
    auto field = "environments[" ~ i.to!string ~ "]";
    auto key = idToText(env.subaccountId);
    if (!env.id.isAssigned || env.tenantId != tenant || env.globalAccountId != account.id ||
        (key in subaccountIds) is null) {
      result.addError("instanceQuota.environment.scope", field, "Environment must have an ID and belong to this account");
      continue;
    }
    auto id = idToText(env.id);
    if ((id in environmentIds) !is null)
      result.addError("instanceQuota.environment.duplicate", field, "Duplicate environment identity in account");
    environmentIds[id] = true;
    environmentsByScope[key] ~= env;
  }

  const(ServiceInstance)[][string] instancesByScope;
  bool[string] instanceIds;
  foreach (i, ref instance; instances) {
    auto field = "instances[" ~ i.to!string ~ "]";
    auto key = idToText(instance.subaccountId);
    if (!instance.id.isAssigned || instance.tenantId != tenant ||
        instance.globalAccountId != account.id || instance.servicePlanId != plan.id ||
        (key in subaccountIds) is null) {
      result.addError("instanceQuota.instance.scope", field, "Instance must have an ID and belong to this account and plan");
      continue;
    }
    auto id = idToText(instance.id);
    if ((id in instanceIds) !is null)
      result.addError("instanceQuota.instance.duplicate", field, "Duplicate instance identity in account");
    instanceIds[id] = true;
    instancesByScope[key] ~= instance;
  }
  if (!result.isValid) return result;

  // Reuse structural/lifecycle validation, rather than maintaining a second
  // definition of valid provider references, statuses or environment ownership.
  foreach (ref subaccount; subaccounts) {
    auto key = idToText(subaccount.id);
    const(Environment)[] localEnvironments;
    const(ServiceInstance)[] localInstances;
    if (auto found = key in environmentsByScope) localEnvironments = *found;
    if (auto found = key in instancesByScope) localInstances = *found;
    auto local = validateServiceInstanceSnapshot(tenant, account.id, subaccount.id,
        subaccount, plan, localEnvironments, localInstances);
    foreach (issue; local.issues) {
      issue.field = "subaccount[" ~ key ~ "]." ~ issue.field;
      result.add(issue);
    }
  }
  if (!result.isValid) return result;

  // quotaUsed is int: reject totals outside its range even for unlimited
  // grants. No overflowing arithmetic or accidental negative reservation.
  long[string] reserved;
  foreach (ref instance; instances) {
    if (!instance.holdsReservation) continue;
    auto key = idToText(instance.subaccountId);
    auto previous = reserved.get(key, 0L);
    if (previous > cast(long) int.max - instance.quotaUnits) {
      result.addError("instanceQuota.range", "subaccount[" ~ key ~ "]", "Reservation total exceeds supported quotaUsed range");
      continue;
    }
    reserved[key] = previous + instance.quotaUnits;
  }
  if (!result.isValid) return result;

  bool[string] consumingGrants;
  foreach (i, ref entitlement; entitlements) {
    if (!entitlement.consumesQuota || !entitlement.subaccountId.isAssigned) continue;
    auto key = idToText(entitlement.subaccountId);
    consumingGrants[key] = true;
    if (entitlement.quotaUsed != reserved.get(key, 0L))
      result.addError("instanceQuota.usageMismatch", "entitlements[" ~ i.to!string ~ "].quotaUsed",
          "Local usage must match the complete live instance reservation total");
  }
  foreach (key, units; reserved)
    if (units > 0 && (key in consumingGrants) is null)
      result.addError("instanceQuota.grantMissing", "subaccount[" ~ key ~ "]",
          "Live service instance reservations require a consuming subaccount entitlement");
  return result;
}

@safe unittest {
  bool hasIssue(ValidationResult result, string code) {
    foreach (issue; result.issues)
      if (issue.code == code) return true;
    return false;
  }

  auto tenant = TenantId("t");
  auto account = GlobalAccount(tenant);
  account.id = GlobalAccountId("g");
  auto plan = ServicePlan(tenant);
  plan.id = ServicePlanId("p");
  plan.maxQuota = 10;
  auto sub = Subaccount(tenant);
  sub.id = SubaccountId("s");
  sub.globalAccountId = account.id;

  auto root = Entitlement(tenant);
  root.id = EntitlementId("root");
  root.globalAccountId = account.id;
  root.servicePlanId = plan.id;
  root.quotaAssigned = 10;
  auto grant = root;
  grant.id = EntitlementId("subgrant");
  grant.subaccountId = sub.id;
  grant.quotaAssigned = 5;
  grant.quotaUsed = 3;

  auto instance = ServiceInstance(tenant);
  instance.id = ServiceInstanceId("001");
  instance.globalAccountId = account.id;
  instance.subaccountId = sub.id;
  instance.servicePlanId = plan.id;
  instance.name = "database";
  instance.quotaUnits = 3;

  assert(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, grant], [], [instance]).isValid);
  auto pending = grant;
  pending.status = EntitlementStatus.pending;
  assert(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, pending], [], [instance]).isValid);
  auto env = Environment(tenant);
  env.id = EnvironmentId("env");
  env.globalAccountId = account.id;
  env.subaccountId = sub.id;
  instance.environmentId = env.id;
  assert(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, grant], [env], [instance]).isValid);
  instance.environmentId = EnvironmentId.init;
  auto actor = UserId("operator");
  instance.markReady("provider-instance", actor);
  assert(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, grant], [], [instance]).isValid);
  instance.beginUpdate(actor);
  assert(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, grant], [], [instance]).isValid);
  instance.markOperationFailed(actor);
  assert(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, grant], [], [instance]).isValid);
  instance.beginDeletion(actor);
  instance.markDeletionFailed(actor);
  assert(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, grant], [], [instance]).isValid);
  auto changed = grant;
  changed.quotaUsed = 0;
  assert(hasIssue(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, changed], [], [instance]),
      "instanceQuota.usageMismatch"));
  assert(hasIssue(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root], [], [instance]),
      "instanceQuota.grantMissing"));
  assert(hasIssue(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, grant], [], [instance, instance]),
      "instanceQuota.instance.duplicate"));
  auto other = sub;
  other.id = SubaccountId("other");
  auto foreign = instance;
  foreign.subaccountId = other.id;
  assert(hasIssue(validateServiceInstanceQuota(tenant, account, plan, [], [sub, other], [root, grant], [], [instance, foreign]),
      "instanceQuota.instance.duplicate"));
  foreign.id = ServiceInstanceId("002");
  foreign.servicePlanId = ServicePlanId("foreign");
  assert(hasIssue(validateServiceInstanceQuota(tenant, account, plan, [], [sub, other], [root, grant], [], [foreign]),
      "instanceQuota.instance.scope"));
  foreign = instance;
  foreign.environmentId = EnvironmentId("not-found");
  assert(hasIssue(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, grant], [], [foreign]),
      "instance.environment.reference"));
  foreign = instance;
  foreign.id = ServiceInstanceId("002");
  foreign.quotaUnits = int.max;
  assert(hasIssue(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, grant], [], [instance, foreign]),
      "instanceQuota.range"));
  instance.beginDeletion(actor);
  instance.confirmDeleted(actor);
  assert(hasIssue(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, grant], [], [instance]),
      "instanceQuota.usageMismatch"));
  grant.quotaUsed = 0;
  assert(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root, grant], [], [instance]).isValid);
  assert(validateServiceInstanceQuota(tenant, account, plan, [], [sub], [root], [], [instance]).isValid);
}
