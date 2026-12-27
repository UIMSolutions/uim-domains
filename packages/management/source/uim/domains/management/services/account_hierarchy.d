// SPDX-License-Identifier: Apache-2.0
module uim.domains.management.services.account_hierarchy;

import uim.domains.management.entities.global_account : GlobalAccount;
import uim.domains.management.entities.directory : AccountDirectory;
import uim.domains.management.entities.subaccount : Subaccount;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.domains.domain.types.ids.helper : idToText;
import uim.foundation.core.validation : ValidationResult;
import std.conv : to;

/// Validate one complete account hierarchy snapshot under a trusted tenant.
/// Directories are optionally rooted in the global account; subaccounts may
/// be attached directly to the account or to a directory. Tenant identity
/// is independent of account identity. All IDs are compared exactly as text.
/// This structural check does not authorize or persist changes.
ValidationResult validateAccountHierarchy(TenantId tenant, const ref GlobalAccount account,
    const AccountDirectory[] directories, const Subaccount[] subaccounts) @safe {
    ValidationResult result;
    if (!tenant.isAssigned || !account.tenantId.isAssigned || account.tenantId != tenant)
        result.addError("account.tenant", "account.tenantId", "Global account must belong to the requested tenant");
    if (!account.id.isAssigned)
        result.addError("account.id", "account.id", "Global account identifier is required");

    // Index only records in scope. Foreign records cannot satisfy a parent lookup.
    size_t[string] directoryIndex;
    bool[] indexed = new bool[directories.length];
    foreach (i, ref directory; directories) {
        auto field = "directories[" ~ i.to!string ~ "]";
        bool inScope = tenant.isAssigned && directory.tenantId.isAssigned &&
            directory.tenantId == tenant && account.id.isAssigned &&
            directory.globalAccountId.isAssigned && directory.globalAccountId == account.id;
        if (!inScope)
            result.addError("directory.scope", field, "Directory must belong to the requested tenant and global account");
        if (!directory.id.isAssigned) {
            result.addError("directory.id", field ~ ".id", "Directory identifier is required");
            continue;
        }
        if (!inScope) continue;
        auto key = idToText(directory.id);
        if ((key in directoryIndex) !is null) {
            result.addError("directory.duplicate", field ~ ".id", "Duplicate directory identifier");
            continue;
        }
        directoryIndex[key] = i;
        indexed[i] = true;
    }

    // Parent indices refer only to in-scope, unique directory records.
    enum noParent = size_t.max;
    size_t[] parents = new size_t[directories.length];
    parents[] = noParent;
    foreach (i, ref directory; directories) {
        if (!indexed[i] || !directory.parentDirectoryId.isAssigned) continue;
        auto parent = idToText(directory.parentDirectoryId) in directoryIndex;
        if (parent is null)
            result.addError("directory.parent", "directories[" ~ i.to!string ~ "].parentDirectoryId",
                "Parent directory is missing or outside the account scope");
        else
            parents[i] = *parent;
    }

    // Iterative three-state traversal: each directory is visited at most once.
    // 0 = unseen, 1 = visiting, 2 = complete. Self-links also form a cycle.
    ubyte[] marks = new ubyte[directories.length];
    foreach (i; 0 .. directories.length) {
        if (!indexed[i] || marks[i] != 0) continue;
        size_t current = i;
        while (current != noParent && marks[current] == 0) {
            marks[current] = 1;
            current = parents[current];
        }
        if (current != noParent && marks[current] == 1)
            result.addError("directory.cycle", "directories[" ~ current.to!string ~ "].parentDirectoryId",
                "Directory hierarchy contains a cycle");
        current = i;
        while (current != noParent && marks[current] == 1) {
            marks[current] = 2;
            current = parents[current];
        }
    }

    bool[string] subaccountIds;
    foreach (i, ref subaccount; subaccounts) {
        auto field = "subaccounts[" ~ i.to!string ~ "]";
        bool inScope = tenant.isAssigned && subaccount.tenantId.isAssigned &&
            subaccount.tenantId == tenant && account.id.isAssigned &&
            subaccount.globalAccountId.isAssigned && subaccount.globalAccountId == account.id;
        if (!inScope)
            result.addError("subaccount.scope", field, "Subaccount must belong to the requested tenant and global account");
        // SubaccountId is currently a legacy string ID; use the existing adapter.
        auto key = idToText(subaccount.id);
        if (key.length == 0)
            result.addError("subaccount.id", field ~ ".id", "Subaccount identifier is required");
        else if (inScope) {
            if ((key in subaccountIds) !is null)
                result.addError("subaccount.duplicate", field ~ ".id", "Duplicate subaccount identifier");
            subaccountIds[key] = true;
        }
        if (inScope && subaccount.parentDirectoryId.isAssigned &&
            (idToText(subaccount.parentDirectoryId) in directoryIndex) is null)
            result.addError("subaccount.parent", field ~ ".parentDirectoryId",
                "Parent directory is missing or outside the account scope");
    }
    return result;
}

@safe unittest {
    import uim.domains.common.globalaccounts.id : GlobalAccountId;
    import uim.domains.common.subaccounts.id : SubaccountId;
    import uim.domains.management.types.ids.directory : DirectoryId;

    bool hasIssue(ValidationResult result, string code) {
        foreach (issue; result.issues)
            if (issue.code == code) return true;
        return false;
    }

    auto tenant = TenantId.fromValue("tenant-a");
    auto otherTenant = TenantId.fromValue("tenant-b");
    GlobalAccount account;
    account.tenantId = tenant;
    account.id = GlobalAccountId.fromValue("000100");

    AccountDirectory root;
    root.tenantId = tenant;
    root.globalAccountId = account.id;
    root.id = DirectoryId.fromValue("0001");
    auto child = root;
    child.id = DirectoryId.fromValue("0002");
    child.parentDirectoryId = root.id;

    Subaccount sub;
    sub.tenantId = tenant;
    sub.globalAccountId = account.id;
    sub.id = SubaccountId("000001");
    sub.parentDirectoryId = child.id;
    auto direct = sub;
    direct.id = SubaccountId("000002");
    direct.parentDirectoryId = DirectoryId.init;

    assert(validateAccountHierarchy(tenant, account, [], []).isValid);
    assert(validateAccountHierarchy(tenant, account, [child, root], [sub, direct]).isValid);
    assert(hasIssue(validateAccountHierarchy(TenantId.init, account, [], []), "account.tenant"));
    assert(hasIssue(validateAccountHierarchy(otherTenant, account, [], []), "account.tenant"));
    GlobalAccount emptyAccount;
    assert(hasIssue(validateAccountHierarchy(tenant, emptyAccount, [], []), "account.id"));
    assert(hasIssue(validateAccountHierarchy(tenant, account, [root, root], []), "directory.duplicate"));
    assert(hasIssue(validateAccountHierarchy(tenant, account, [child], []), "directory.parent"));
    assert(hasIssue(validateAccountHierarchy(tenant, account, [root], [sub]), "subaccount.parent"));
    assert(hasIssue(validateAccountHierarchy(tenant, account, [root, child], [sub, sub]), "subaccount.duplicate"));

    auto foreign = root;
    foreign.tenantId = otherTenant;
    auto foreignResult = validateAccountHierarchy(tenant, account, [child, foreign], []);
    assert(hasIssue(foreignResult, "directory.scope") && hasIssue(foreignResult, "directory.parent"));
    foreign = root;
    foreign.globalAccountId = GlobalAccountId.fromValue("000200");
    assert(hasIssue(validateAccountHierarchy(tenant, account, [child, foreign], []), "directory.scope"));

    auto foreignSub = sub;
    foreignSub.tenantId = otherTenant;
    assert(hasIssue(validateAccountHierarchy(tenant, account, [root, child], [foreignSub]), "subaccount.scope"));
    foreignSub = sub;
    foreignSub.globalAccountId = GlobalAccountId.fromValue("000200");
    assert(hasIssue(validateAccountHierarchy(tenant, account, [root, child], [foreignSub]), "subaccount.scope"));
    assert(hasIssue(validateAccountHierarchy(tenant, account, [], [Subaccount.init]), "subaccount.id"));
    assert(hasIssue(validateAccountHierarchy(tenant, account, [AccountDirectory.init], []), "directory.id"));

    auto cyclic = root;
    cyclic.parentDirectoryId = child.id;
    assert(hasIssue(validateAccountHierarchy(tenant, account, [cyclic, child], []), "directory.cycle"));
    cyclic.parentDirectoryId = cyclic.id;
    assert(hasIssue(validateAccountHierarchy(tenant, account, [cyclic], []), "directory.cycle"));

    // Validation does not modify the source objects.
    assert(!root.parentDirectoryId.isAssigned && sub.parentDirectoryId == child.id);
}
