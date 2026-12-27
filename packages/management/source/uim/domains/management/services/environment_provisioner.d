/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
module uim.domains.management.services.environment_provisioner;

import uim.domains.management;
import uim.foundation.core.validation : ValidationResult;
import std.conv : to;

mixin(ShowModule!());

@safe:

/// Result of provisioning validation.
struct ProvisionValidation {
  bool valid;
  string reason;
}

/// Domain service: validates environment provisioning constraints.
class EnvironmentProvisioner {
  /// Legacy entry point. Caller supplies an authorized, prefiltered subaccount snapshot.
  /// Use validateScopedProvisioning for explicit identity and scope validation.
  ProvisionValidation validateProvisioning(EnvironmentType envType, string planName,
      const Subaccount subaccount, const Environment[] existingInstances) const {
    if (subaccount.status != SubaccountStatus.active)
      return ProvisionValidation(false, "Subaccount must be in active status to provision environments");

    if (planName.length == 0)
      return ProvisionValidation(false, "Plan name is required for environment provisioning");

    // Only one Cloud Foundry org and one Kyma runtime per subaccount
    if (envType == EnvironmentType.cloudFoundry || envType == EnvironmentType.kyma)
      foreach (inst; existingInstances)
        if (inst.environmentType == envType && inst.isLive)
          return ProvisionValidation(false, "Only one " ~ enumName(envType) ~ " environment allowed per subaccount");

    return ProvisionValidation(true, "");
  }

  /// Validate provisioning against a trusted tenant/account/subaccount and a complete
  /// snapshot. This is domain validation, not authorization or resource reservation.
  ValidationResult validateScopedProvisioning(TenantId tenant, GlobalAccountId account,
      SubaccountId target, EnvironmentType envType, string planName,
      const Subaccount subaccount, const Environment[] existingInstances) const {
    ValidationResult result;
    if (!tenant.isAssigned || !account.isAssigned || !target.isAssigned) {
      result.addError("environment.scope.required", "scope",
          "Tenant, global account and subaccount identifiers are required");
      return result;
    }

    if (!subaccount.tenantId.isAssigned || subaccount.tenantId != tenant ||
        !subaccount.globalAccountId.isAssigned || subaccount.globalAccountId != account ||
        !subaccount.id.isAssigned || subaccount.id != target)
      result.addError("environment.subaccount.scope", "subaccount",
          "Subaccount must match the requested tenant, global account and subaccount");

    bool[string] seen;
    foreach (i, ref instance; existingInstances) {
      auto field = "existingInstances[" ~ i.to!string ~ "]";
      if (!instance.tenantId.isAssigned || instance.tenantId != tenant ||
          !instance.globalAccountId.isAssigned || instance.globalAccountId != account ||
          !instance.subaccountId.isAssigned || instance.subaccountId != target)
        result.addError("environment.instance.scope", field,
            "Environment must belong to the requested tenant, global account and subaccount");
      if (!instance.id.isAssigned) {
        result.addError("environment.instance.id", field ~ ".id",
            "Environment identifier is required");
        continue;
      }
      auto key = idToText(instance.id);
      if ((key in seen) !is null)
        result.addError("environment.instance.duplicate", field ~ ".id",
            "Duplicate environment identifier");
      seen[key] = true;
    }

    // Do not evaluate multiplicity against a foreign or malformed snapshot.
    if (!result.isValid)
      return result;

    // Share existing runtime and lifecycle rules rather than duplicating them.
    auto provision = validateProvisioning(envType, planName, subaccount, existingInstances);
    if (!provision.valid)
      result.addError("environment.provisioning.constraint", "environment", provision.reason);
    return result;
  }

  /// Determine if an environment can be deleted.
  bool canDelete(const Environment inst) const {
    return inst.status == EnvironmentStatus.active
      || inst.status == EnvironmentStatus.error || inst.status == EnvironmentStatus.suspended;
  }
}

///
unittest {
  mixin(ShowTest!("EnvironmentProvisioner"));

  auto p = new EnvironmentProvisioner();
  auto sub = Subaccount(TenantId("t"));
  auto cf = Environment(TenantId("t"));
  cf.status = EnvironmentStatus.active;

  assert(p.validateProvisioning(EnvironmentType.kyma, "standard", sub, [cf]).valid);
  assert(!p.validateProvisioning(EnvironmentType.cloudFoundry, "standard", sub, [cf]).valid);
  assert(!p.validateProvisioning(EnvironmentType.abap, "", sub, []).valid);
  sub.status = SubaccountStatus.suspended;
  assert(!p.validateProvisioning(EnvironmentType.abap, "standard", sub, []).valid);
  assert(p.canDelete(cf));
}

@safe unittest {
  bool hasIssue(ValidationResult result, string code) {
    foreach (issue; result.issues)
      if (issue.code == code) return true;
    return false;
  }

  auto p = new EnvironmentProvisioner();
  auto tenant = TenantId("t");
  auto account = GlobalAccountId("account");
  auto target = SubaccountId("000001");
  auto sub = Subaccount(tenant);
  sub.id = target;
  sub.globalAccountId = account;

  auto cf = Environment(tenant);
  cf.id = EnvironmentId("env-1");
  cf.globalAccountId = account;
  cf.subaccountId = target;
  cf.status = EnvironmentStatus.active;

  assert(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.kyma, "standard", sub, [cf]).isValid);
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.cloudFoundry,
      "standard", sub, [cf]), "environment.provisioning.constraint"));
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.abap,
      "", sub, []), "environment.provisioning.constraint"));

  assert(hasIssue(p.validateScopedProvisioning(TenantId.init, account, target, EnvironmentType.kyma,
      "standard", sub, []), "environment.scope.required"));
  assert(hasIssue(p.validateScopedProvisioning(tenant, GlobalAccountId.init, target, EnvironmentType.kyma,
      "standard", sub, []), "environment.scope.required"));
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, SubaccountId.init, EnvironmentType.kyma,
      "standard", sub, []), "environment.scope.required"));

  auto wrongSub = sub;
  wrongSub.tenantId = TenantId("other");
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.kyma,
      "standard", wrongSub, []), "environment.subaccount.scope"));
  wrongSub = sub;
  wrongSub.globalAccountId = GlobalAccountId("other");
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.kyma,
      "standard", wrongSub, []), "environment.subaccount.scope"));
  wrongSub = sub;
  wrongSub.id = SubaccountId("000002");
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.kyma,
      "standard", wrongSub, []), "environment.subaccount.scope"));
  wrongSub = sub;
  wrongSub.id = SubaccountId.init;
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.kyma,
      "standard", wrongSub, []), "environment.subaccount.scope"));

  auto foreign = cf;
  foreign.tenantId = TenantId("other");
  auto invalid = p.validateScopedProvisioning(tenant, account, target, EnvironmentType.cloudFoundry,
      "standard", sub, [foreign]);
  assert(hasIssue(invalid, "environment.instance.scope"));
  assert(!hasIssue(invalid, "environment.provisioning.constraint"));
  foreign = cf;
  foreign.globalAccountId = GlobalAccountId("other");
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.kyma,
      "standard", sub, [foreign]), "environment.instance.scope"));
  foreign = cf;
  foreign.subaccountId = SubaccountId("000002");
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.kyma,
      "standard", sub, [foreign]), "environment.instance.scope"));
  foreign = cf;
  foreign.subaccountId = SubaccountId.init;
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.kyma,
      "standard", sub, [foreign]), "environment.instance.scope"));

  auto missing = cf;
  missing.id = EnvironmentId.init;
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.kyma,
      "standard", sub, [missing]), "environment.instance.id"));
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.kyma,
      "standard", sub, [cf, cf]), "environment.instance.duplicate"));

  // Explicit regression coverage of the legacy multiplicity/lifecycle policy.
  foreach (status; [EnvironmentStatus.creating, EnvironmentStatus.suspended]) {
    auto existing = cf;
    existing.status = status;
    assert(!p.validateScopedProvisioning(tenant, account, target, EnvironmentType.cloudFoundry,
        "standard", sub, [existing]).isValid);
  }
  foreach (status; [EnvironmentStatus.deleting, EnvironmentStatus.error]) {
    auto existing = cf;
    existing.status = status;
    assert(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.cloudFoundry,
        "standard", sub, [existing]).isValid);
  }
  sub.status = SubaccountStatus.suspended;
  assert(hasIssue(p.validateScopedProvisioning(tenant, account, target, EnvironmentType.kyma,
      "standard", sub, []), "environment.provisioning.constraint"));
}
