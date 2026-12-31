// SPDX-License-Identifier: Apache-2.0
/// Provider-independent compute and single-attachment block storage rules.
module uim.domains.management.services.compute;

import uim.foundation.core.datatypes.identifiers.typed : StringId;
import uim.domains.domain.types.ids.tenant : TenantId;
import uim.domains.common.globalaccounts.id : GlobalAccountId;
import uim.domains.common.subaccounts.id : SubaccountId;

@safe:

alias ComputeInstanceId = StringId!"ComputeInstance";
alias BlockVolumeId = StringId!"BlockVolume";

struct ComputeScope {
    TenantId tenant;
    GlobalAccountId account;
    SubaccountId subaccount;

    bool assigned() const {
        return tenant.isAssigned && account.isAssigned && subaccount.isAssigned;
    }
}

enum ComputeState { unknown, creating, running, stopped, restarting, failed }
enum BlockState { unknown, creating, available, inUse, failed }

/// Caller supplies an authorized scope and persists changes atomically.
/// Provider callbacks must be correlated with the current operation externally.
struct ComputeInstance {
    ComputeScope owner;
    ComputeInstanceId id;
    ComputeState state;

    bool transition(ComputeScope scopeId, ComputeState next) {
        if (!scopeId.assigned || owner != scopeId || !id.isAssigned)
            return false;
        with (ComputeState) {
            const allowed = (state == stopped && next == running) ||
                (state == running && (next == stopped || next == restarting)) ||
                ((state == creating || state == restarting) && (next == running || next == failed));
            if (!allowed)
                return false;
        }
        state = next;
        return true;
    }
}

struct BlockVolume {
    ComputeScope owner;
    BlockVolumeId id;
    BlockState state;
    ComputeInstanceId attachedTo;

    bool canDelete(ComputeScope scopeId) const {
        return scopeId.assigned && owner == scopeId && id.isAssigned &&
            state == BlockState.available && !attachedTo.isAssigned;
    }

    bool attach(ComputeScope scopeId, const ComputeInstance target) {
        if (!canDelete(scopeId) || target.owner != scopeId || !target.id.isAssigned ||
            (target.state != ComputeState.running && target.state != ComputeState.stopped))
            return false;
        attachedTo = target.id;
        state = BlockState.inUse;
        return true;
    }

    bool detach(ComputeScope scopeId, ComputeInstanceId expected) {
        if (!scopeId.assigned || owner != scopeId || !id.isAssigned ||
            state != BlockState.inUse || !expected.isAssigned || attachedTo != expected)
            return false;
        attachedTo = ComputeInstanceId.init;
        state = BlockState.available;
        return true;
    }
}

unittest {
    auto s = ComputeScope(TenantId("t"), GlobalAccountId("g"), SubaccountId("s"));
    auto vm = ComputeInstance(s, ComputeInstanceId("001"), ComputeState.creating);
    auto disk = BlockVolume(s, BlockVolumeId("d"), BlockState.available);
    assert(!disk.attach(s, vm));
    assert(!vm.transition(s, ComputeState.stopped));
    assert(vm.transition(s, ComputeState.running));
    assert(vm.transition(s, ComputeState.restarting));
    assert(!disk.attach(s, vm));
    assert(vm.transition(s, ComputeState.running));
    assert(vm.transition(s, ComputeState.stopped));
    foreach (other; [ComputeScope.init, ComputeScope(TenantId("x"), s.account, s.subaccount),
        ComputeScope(s.tenant, GlobalAccountId("x"), s.subaccount),
        ComputeScope(s.tenant, s.account, SubaccountId("x"))]) {
        assert(!vm.transition(other, ComputeState.running));
        assert(!disk.canDelete(other));
        assert(!disk.attach(other, vm));
        auto foreign = vm;
        foreign.owner = other;
        assert(!disk.attach(s, foreign));
    }
    assert(vm.state == ComputeState.stopped);
    assert(disk.attach(s, vm));
    assert(!disk.canDelete(s));
    assert(!disk.attach(s, vm));
    assert(!disk.detach(ComputeScope.init, vm.id));
    assert(!disk.detach(s, ComputeInstanceId("1")));
    assert(disk.attachedTo == vm.id && disk.state == BlockState.inUse);
    assert(disk.detach(s, vm.id));
    assert(!disk.detach(s, vm.id));
    assert(disk.canDelete(s));
    assert(vm.transition(s, ComputeState.running));
}
