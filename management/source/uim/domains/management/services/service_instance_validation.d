// SPDX-License-Identifier: Apache-2.0
module uim.domains.management.services.service_instance_validation;

import uim.domains.management;
import uim.foundation.core.validation : ValidationResult;
import std.conv : to;
import std.string : strip;

/// Validate an authorized candidate snapshot for one subaccount and plan.
/// The caller provides all referenced live environments and instance records.
/// This is structural validation, not eligibility, quota reservation or authorization.
ValidationResult validateServiceInstanceSnapshot(TenantId tenant, GlobalAccountId account,
    SubaccountId target, const Subaccount subaccount, const ServicePlan plan,
    const Environment[] environments, const ServiceInstance[] instances) @safe {
  ValidationResult result;
  if (!tenant.isAssigned || !account.isAssigned || !target.isAssigned) {
    result.addError("instance.scope.required", "scope", "Tenant, global account and subaccount are required");
    return result;
  }
  if (subaccount.tenantId != tenant || subaccount.globalAccountId != account || subaccount.id != target)
    result.addError("instance.subaccount.scope", "subaccount", "Subaccount must match trusted scope");
  if (!plan.id.isAssigned || plan.tenantId != tenant)
    result.addError("instance.plan.scope", "plan", "Service plan must belong to the requested tenant");

  bool[string] environmentIds;
  foreach (i, ref env; environments) {
    auto field = "environments[" ~ i.to!string ~ "]";
    if (env.tenantId != tenant || env.globalAccountId != account || env.subaccountId != target) {
      result.addError("instance.environment.scope", field, "Environment is outside the trusted scope");
      continue;
    }
    if (!env.id.isAssigned) {
      result.addError("instance.environment.id", field ~ ".id", "Environment identifier is required");
      continue;
    }
    auto key = idToText(env.id);
    if ((key in environmentIds) !is null)
      result.addError("instance.environment.duplicate", field ~ ".id", "Duplicate environment identifier");
    environmentIds[key] = true;
  }

  bool[string] instanceIds;
  foreach (i, ref instance; instances) {
    auto field = "instances[" ~ i.to!string ~ "]";
    if (instance.tenantId != tenant || instance.globalAccountId != account ||
        instance.subaccountId != target || !instance.servicePlanId.isAssigned ||
        instance.servicePlanId != plan.id)
      result.addError("instance.scope", field, "Service instance is outside the trusted scope or plan");
    if (!instance.id.isAssigned)
      result.addError("instance.id", field ~ ".id", "Service instance identifier is required");
    else {
      auto key = idToText(instance.id);
      if ((key in instanceIds) !is null)
        result.addError("instance.duplicate", field ~ ".id", "Duplicate service instance identifier");
      instanceIds[key] = true;
    }

    if (instance.name.strip.length == 0)
      result.addError("instance.name", field ~ ".name", "Service instance name is required");
    if (instance.quotaUnits <= 0)
      result.addError("instance.quota", field ~ ".quotaUnits", "Quota units must be positive");
    if (instance.holdsReservation && instance.environmentId.isAssigned &&
        (idToText(instance.environmentId) in environmentIds) is null)
      result.addError("instance.environment.reference", field ~ ".environmentId",
          "Referenced environment is missing or outside the trusted scope");

    switch (instance.status) {
      case ServiceInstanceStatus.ready:
      case ServiceInstanceStatus.updating:
        if (instance.providerResourceReference.length == 0)
          result.addError("instance.provider.reference", field ~ ".providerResourceReference",
              "Ready and updating instances require an opaque provider reference");
        break;
      case ServiceInstanceStatus.deleted:
        if (instance.providerResourceReference.length != 0)
          result.addError("instance.deleted.reference", field ~ ".providerResourceReference",
              "Deleted instances must clear the provider reference");
        break;
      case ServiceInstanceStatus.creating:
      case ServiceInstanceStatus.failed:
      case ServiceInstanceStatus.deleting:
      case ServiceInstanceStatus.deletionFailed:
        break;
      default:
        result.addError("instance.status", field ~ ".status", "Unexpected service instance status");
        break;
    }
  }
  return result;
}

@safe unittest {
  bool hasIssue(ValidationResult result, string code) {
    foreach (issue; result.issues)
      if (issue.code == code) return true;
    return false;
  }

  auto tenant = TenantId("t");
  auto account = GlobalAccountId("g");
  auto target = SubaccountId("s");
  auto sub = Subaccount(tenant);
  sub.id = target;
  sub.globalAccountId = account;
  auto plan = ServicePlan(tenant);
  plan.id = ServicePlanId("p");

  auto env = Environment(tenant);
  env.id = EnvironmentId("e");
  env.globalAccountId = account;
  env.subaccountId = target;

  auto instance = ServiceInstance(tenant);
  instance.id = ServiceInstanceId("001");
  instance.globalAccountId = account;
  instance.subaccountId = target;
  instance.servicePlanId = plan.id;
  instance.name = "database";

  assert(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [], [instance]).isValid);
  instance.environmentId = env.id;
  assert(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [env], [instance]).isValid);
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [], [instance]),
      "instance.environment.reference"));
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [env, env], [instance]),
      "instance.environment.duplicate"));
  auto foreignEnv = env;
  foreignEnv.tenantId = TenantId("foreign");
  auto invalid = validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [foreignEnv], [instance]);
  assert(hasIssue(invalid, "instance.environment.scope") && hasIssue(invalid, "instance.environment.reference"));
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [env], [instance, instance]),
      "instance.duplicate"));

  auto changed = instance;
  changed.id = ServiceInstanceId.init;
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [env], [changed]), "instance.id"));
  changed = instance;
  changed.globalAccountId = GlobalAccountId("other");
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [env], [changed]), "instance.scope"));
  changed = instance;
  changed.subaccountId = SubaccountId("other");
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [env], [changed]), "instance.scope"));
  changed = instance;
  changed.servicePlanId = ServicePlanId("other");
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [env], [changed]), "instance.scope"));
  changed = instance;
  changed.tenantId = TenantId("other");
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [env], [changed]), "instance.scope"));
  changed = instance;
  changed.quotaUnits = 0;
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [env], [changed]), "instance.quota"));
  changed = instance;
  changed.name = " ";
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [env], [changed]), "instance.name"));
  changed = instance;
  changed.status = ServiceInstanceStatus.ready;
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [env], [changed]),
      "instance.provider.reference"));
  changed.status = ServiceInstanceStatus.deleted;
  changed.providerResourceReference = "old";
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [], [changed]),
      "instance.deleted.reference"));
  changed.providerResourceReference = "";
  assert(validateServiceInstanceSnapshot(tenant, account, target, sub, plan, [], [changed]).isValid);

  auto wrongPlan = plan;
  wrongPlan.tenantId = TenantId("other");
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, sub, wrongPlan, [env], [instance]),
      "instance.plan.scope"));
  auto wrongSub = sub;
  wrongSub.id = SubaccountId("other");
  assert(hasIssue(validateServiceInstanceSnapshot(tenant, account, target, wrongSub, plan, [env], [instance]),
      "instance.subaccount.scope"));
  assert(hasIssue(validateServiceInstanceSnapshot(TenantId.init, account, target, sub, plan, [env], [instance]),
      "instance.scope.required"));
}
