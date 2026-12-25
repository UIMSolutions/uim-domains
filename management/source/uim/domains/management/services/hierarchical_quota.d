// SPDX-License-Identifier: Apache-2.0
module uim.domains.management.services.hierarchical_quota;

import uim.domains.management.entities.global_account : GlobalAccount;
import uim.domains.management.entities.directory : AccountDirectory;
import uim.domains.management.entities.subaccount : Subaccount;
import uim.domains.management.entities.entitlement : Entitlement;
import uim.domains.management.entities.service_plan : ServicePlan;
import uim.domains.management.enumerations.statuses : EntitlementStatus;
import uim.domains.management.services.account_hierarchy : validateAccountHierarchy;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.domains.domain.types.ids.helper : idToText;
import uim.foundation.core.validation : ValidationResult;
import std.conv : to;

/// Validate one complete candidate account/plan snapshot using delegated quota.
/// Root entitlement is the granted account capacity; each consuming child grant
/// draws only from its immediate ancestor. quotaUsed means local live usage.
/// Flat entitlement APIs remain unchanged. Caller authorizes and persists atomically.
ValidationResult validateHierarchicalQuota(TenantId tenant, const ref GlobalAccount account,
    const ServicePlan plan, const AccountDirectory[] directories,
    const Subaccount[] subaccounts, const Entitlement[] entitlements) @safe {
    auto result = validateAccountHierarchy(tenant, account, directories, subaccounts);
    if (!plan.id.isAssigned || !plan.tenantId.isAssigned || plan.tenantId != tenant)
        result.addError("quota.plan.scope", "plan", "Service plan must belong to the requested tenant");
    if (plan.maxQuota < 0)
        result.addError("quota.plan.limit", "plan.maxQuota", "Plan maximum must not be negative");
    if (!result.isValid) return result;

    // Keys are tagged by entity kind; equal textual IDs in different kinds are distinct.
    enum rootKey = "root";
    string[string] parentByScope;
    parentByScope[rootKey] = "";
    foreach (ref directory; directories) {
        auto key = "d:" ~ idToText(directory.id);
        parentByScope[key] = directory.parentDirectoryId.isAssigned
            ? "d:" ~ idToText(directory.parentDirectoryId) : rootKey;
    }
    foreach (ref subaccount; subaccounts) {
        auto key = "s:" ~ idToText(subaccount.id);
        parentByScope[key] = subaccount.parentDirectoryId.isAssigned
            ? "d:" ~ idToText(subaccount.parentDirectoryId) : rootKey;
    }

    bool[string] seenIds;
    size_t[string] grantByScope;
    string[] scopeKeys = new string[entitlements.length];
    foreach (i, ref grant; entitlements) {
        auto field = "entitlements[" ~ i.to!string ~ "]";
        if (!grant.tenantId.isAssigned || grant.tenantId != tenant ||
            !grant.globalAccountId.isAssigned || grant.globalAccountId != account.id ||
            !grant.servicePlanId.isAssigned || grant.servicePlanId != plan.id)
            result.addError("quota.grant.scope", field, "Entitlement is outside the tenant, account or plan");
        if (!grant.id.isAssigned)
            result.addError("quota.grant.id", field ~ ".id", "Entitlement identifier is required");
        else {
            auto id = idToText(grant.id);
            if ((id in seenIds) !is null)
                result.addError("quota.grant.duplicate", field ~ ".id", "Duplicate entitlement identifier");
            seenIds[id] = true;
        }

        if (grant.directoryId.isAssigned && grant.subaccountId.isAssigned) {
            result.addError("quota.grant.ambiguous", field, "Choose exactly one child scope, or neither for root");
            continue;
        }
        auto key = grant.directoryId.isAssigned ? "d:" ~ idToText(grant.directoryId)
            : grant.subaccountId.isAssigned ? "s:" ~ idToText(grant.subaccountId) : rootKey;
        scopeKeys[i] = key;
        if ((key in parentByScope) is null) {
            result.addError("quota.grant.target", field, "Entitlement target is missing from the account hierarchy");
            continue;
        }

        if (grant.quotaAssigned < 0 || grant.quotaUsed < 0)
            result.addError("quota.grant.amount", field, "Quota amounts must not be negative");
        if (!grant.consumesQuota) {
            if (grant.status != EntitlementStatus.revoked && grant.status != EntitlementStatus.expired)
                result.addError("quota.grant.status", field ~ ".status", "Unexpected entitlement status");
            if (grant.quotaUsed != 0)
                result.addError("quota.grant.inactiveUsage", field ~ ".quotaUsed",
                    "Inactive entitlements must not carry local live usage");
            continue;
        }
        if (!grant.unlimited && grant.quotaAssigned == 0)
            result.addError("quota.grant.amount", field ~ ".quotaAssigned", "Finite live grant must be positive");
        if (!grant.unlimited && grant.quotaUsed > grant.quotaAssigned)
            result.addError("quota.grant.usage", field ~ ".quotaUsed", "Local usage exceeds granted capacity");
        if ((key in grantByScope) !is null)
            result.addError("quota.grant.ambiguous", field, "More than one consuming grant for this scope and plan");
        else
            grantByScope[key] = i;
    }
    if (!result.isValid) return result;

    // An empty pool is valid. Every consuming child must have a consuming immediate parent.
    auto root = rootKey in grantByScope;
    if (root !is null && plan.maxQuota > 0) {
        auto grant = entitlements[*root];
        if (grant.unlimited || grant.quotaAssigned > plan.maxQuota)
            result.addError("quota.root.limit", "plan.maxQuota", "Account root grant exceeds finite plan maximum");
    }

    // Subtract from each finite parent, avoiding sums and integer overflow.
    int[string] remaining;
    foreach (key, i; grantByScope) {
        if (!entitlements[i].unlimited)
            remaining[key] = entitlements[i].quotaAssigned - entitlements[i].quotaUsed;
    }

    foreach (i, ref grant; entitlements) {
        if (!grant.consumesQuota || scopeKeys[i] == rootKey) continue;
        auto field = "entitlements[" ~ i.to!string ~ "]";
        auto parentKey = parentByScope[scopeKeys[i]];
        auto parent = parentKey in grantByScope;
        if (parent is null) {
            result.addError("quota.parent.missing", field, "Consuming immediate parent grant is required");
            continue;
        }
        if (entitlements[*parent].unlimited) continue;
        if (grant.unlimited) {
            result.addError("quota.parent.unlimited", field, "Finite parent cannot delegate unlimited capacity");
            continue;
        }
        if (grant.quotaAssigned > remaining[parentKey])
            result.addError("quota.parent.limit", field, "Direct delegations plus local usage exceed parent capacity");
        else
            remaining[parentKey] -= grant.quotaAssigned;
    }

    return result;
}

@safe unittest {
    import uim.domains.common.globalaccounts.id : GlobalAccountId;
    import uim.domains.common.subaccounts.id : SubaccountId;
    import uim.domains.management.types.ids.directory : DirectoryId;
    import uim.domains.management.types.ids.entitlement : EntitlementId;
    import uim.domains.management.types.ids.serviceplan : ServicePlanId;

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
    plan.maxQuota = 100;

    AccountDirectory a;
    a.tenantId = tenant;
    a.id = DirectoryId("a");
    a.globalAccountId = account.id;
    auto b = a;
    b.id = DirectoryId("b");
    auto s1 = Subaccount(tenant);
    s1.id = SubaccountId("a"); // same text as directory A, different kind
    s1.globalAccountId = account.id;
    s1.parentDirectoryId = a.id;
    auto s2 = s1;
    s2.id = SubaccountId("s2");

    auto root = Entitlement(tenant);
    root.id = EntitlementId("root");
    root.globalAccountId = account.id;
    root.servicePlanId = plan.id;
    root.quotaAssigned = 100;
    auto ga = root;
    ga.id = EntitlementId("ga");
    ga.directoryId = a.id;
    ga.quotaAssigned = 60;
    auto gb = ga;
    gb.id = EntitlementId("gb");
    gb.directoryId = b.id;
    gb.quotaAssigned = 40;
    auto g1 = root;
    g1.id = EntitlementId("g1");
    g1.subaccountId = s1.id;
    g1.quotaAssigned = 35;
    auto g2 = g1;
    g2.id = EntitlementId("g2");
    g2.subaccountId = s2.id;
    g2.quotaAssigned = 25;

    assert(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2], []).isValid);
    assert(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [g2, ga, root, gb, g1]).isValid); // order-independent, no root double counting
    auto nested = a;
    nested.id = DirectoryId("nested");
    nested.parentDirectoryId = a.id;
    auto nestedGrant = ga;
    nestedGrant.id = EntitlementId("nested");
    nestedGrant.directoryId = nested.id;
    auto nestedSub = s1;
    nestedSub.parentDirectoryId = nested.id;
    auto nestedSub2 = s2;
    nestedSub2.parentDirectoryId = nested.id;
    assert(validateHierarchicalQuota(tenant, account, plan, [a, b, nested], [nestedSub, nestedSub2],
        [root, ga, gb, nestedGrant, g1, g2]).isValid);
    nestedGrant.quotaAssigned = 59;
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b, nested], [nestedSub, nestedSub2],
        [root, ga, gb, nestedGrant, g1, g2]), "quota.parent.limit"));
    auto changed = g2;
    changed.quotaAssigned = 26;
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, ga, gb, g1, changed]), "quota.parent.limit"));
    auto reduced = root;
    reduced.quotaAssigned = 99;
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [reduced, ga, gb]), "quota.parent.limit"));
    auto used = ga;
    used.quotaUsed = 1;
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, used, gb, g1, g2]), "quota.parent.limit"));

    auto moved = s2;
    moved.parentDirectoryId = b.id;
    auto b1 = s2;
    b1.id = SubaccountId("b1");
    b1.parentDirectoryId = b.id;
    auto g3 = g2;
    g3.id = EntitlementId("g3");
    g3.subaccountId = b1.id;
    g3.quotaAssigned = 20;
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, moved, b1],
        [root, ga, gb, g1, g2, g3]), "quota.parent.limit"));
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, g1]), "quota.parent.missing"));

    changed = ga;
    changed.unlimited = true;
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, changed]), "quota.parent.unlimited"));
    auto infiniteRoot = root;
    infiniteRoot.unlimited = true;
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [infiniteRoot, ga]), "quota.root.limit"));
    auto unlimitedPlan = plan;
    unlimitedPlan.maxQuota = 0;
    assert(validateHierarchicalQuota(tenant, account, unlimitedPlan, [a, b], [s1, s2],
        [infiniteRoot, changed, g1, gb]).isValid);

    changed = g1;
    changed.tenantId = TenantId("foreign");
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, ga, changed]), "quota.grant.scope"));
    changed = g1;
    changed.globalAccountId = GlobalAccountId("foreign");
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, ga, changed]), "quota.grant.scope"));
    changed = g1;
    changed.servicePlanId = ServicePlanId("foreign");
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, ga, changed]), "quota.grant.scope"));
    changed = g1;
    changed.subaccountId = SubaccountId("missing");
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, ga, changed]), "quota.grant.target"));
    changed = g1;
    changed.directoryId = a.id;
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, ga, changed]), "quota.grant.ambiguous"));
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, ga, g1, g1]), "quota.grant.duplicate"));
    changed = ga;
    changed.id = EntitlementId("other-ga");
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, ga, changed]), "quota.grant.ambiguous"));
    changed = ga;
    changed.quotaAssigned = -1;
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, changed]), "quota.grant.amount"));
    changed = ga;
    changed.status = EntitlementStatus.pending;
    assert(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, changed, g1]).isValid);
    changed.status = EntitlementStatus.revoked;
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, changed, g1]), "quota.parent.missing"));
    changed.quotaUsed = 1;
    assert(hasIssue(validateHierarchicalQuota(tenant, account, plan, [a, b], [s1, s2],
        [root, changed]), "quota.grant.inactiveUsage"));

    // Widening is unnecessary: subtraction guards even int.max direct delegations.
    auto hugePlan = plan;
    hugePlan.maxQuota = int.max;
    auto hugeRoot = root;
    hugeRoot.quotaAssigned = int.max;
    auto hugeA = ga;
    hugeA.quotaAssigned = int.max;
    assert(hasIssue(validateHierarchicalQuota(tenant, account, hugePlan, [a, b], [s1, s2],
        [hugeRoot, hugeA, gb]), "quota.parent.limit"));
}
