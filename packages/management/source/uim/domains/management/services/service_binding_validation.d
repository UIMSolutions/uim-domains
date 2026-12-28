// SPDX-License-Identifier: Apache-2.0
module uim.domains.management.services.service_binding_validation;

import uim.domains.management;
import uim.foundation.core.validation : ValidationResult;
import uim.foundation.core.errors : Outcome, ErrorContext;
import uim.domains.domain.validation : validatedDomainValue;
import std.conv : to;

/// Application-resolved consumer identity, not a second application entity.
/// Caller must resolve from an authoritative source under the trusted scope.
struct BindingConsumerScope {
  TenantId tenantId;
  GlobalAccountId globalAccountId;
  SubaccountId subaccountId;
  ApplicationId applicationId;
}

/// Validate a complete instance binding snapshot. Existing bindings may remain
/// during instance updates/failures; new binding requests need a ready instance.
ValidationResult validateServiceBindingSnapshot(TenantId tenant, GlobalAccountId account,
    SubaccountId target, const ServiceInstance instance, const BindingConsumerScope[] consumers,
    const PlatformServiceBinding[] bindings) @safe {
  ValidationResult result;
  if (!tenant.isAssigned || !account.isAssigned || !target.isAssigned ||
      !instance.id.isAssigned || instance.tenantId != tenant ||
      instance.globalAccountId != account || instance.subaccountId != target) {
    result.addError("binding.instance.scope", "instance", "Instance must match trusted tenant, account and subaccount");
    return result;
  }

  bool[string] consumerIds;
  foreach (i, ref consumer; consumers) {
    auto field = "consumers[" ~ i.to!string ~ "]";
    if (!consumer.applicationId.isAssigned || consumer.tenantId != tenant ||
        consumer.globalAccountId != account || consumer.subaccountId != target) {
      result.addError("binding.consumer.scope", field, "Consumer must belong to the trusted scope");
      continue;
    }
    auto key = idToText(consumer.applicationId);
    if ((key in consumerIds) !is null)
      result.addError("binding.consumer.duplicate", field, "Duplicate consumer identity");
    consumerIds[key] = true;
  }

  bool[string] bindingIds;
  bool[string] liveConsumers;
  foreach (i, ref binding; bindings) {
    auto field = "bindings[" ~ i.to!string ~ "]";
    if (binding.tenantId != tenant || binding.globalAccountId != account ||
        binding.subaccountId != target || binding.serviceInstanceId != instance.id)
      result.addError("binding.scope", field, "Binding is outside the trusted scope or instance");
    if (!binding.id.isAssigned)
      result.addError("binding.id", field ~ ".id", "Binding identifier is required");
    else {
      auto key = idToText(binding.id);
      if ((key in bindingIds) !is null)
        result.addError("binding.duplicate", field ~ ".id", "Duplicate binding identifier");
      bindingIds[key] = true;
    }

    if (!binding.applicationId.isAssigned)
      result.addError("binding.consumer.id", field ~ ".applicationId", "Application identifier is required");
    else if (binding.blocksInstanceDeletion) {
      auto key = idToText(binding.applicationId);
      if ((key in consumerIds) is null)
        result.addError("binding.consumer.reference", field ~ ".applicationId", "Live consumer is missing or foreign");
      if ((key in liveConsumers) !is null)
        result.addError("binding.consumer.conflict", field, "Only one nonterminal binding per instance and consumer");
      liveConsumers[key] = true;
    }
    if (binding.blocksInstanceDeletion &&
        (instance.status == ServiceInstanceStatus.deleting || instance.status == ServiceInstanceStatus.deletionFailed ||
         instance.status == ServiceInstanceStatus.deleted))
      result.addError("binding.instance.lifecycle", field, "Instance cleanup conflicts with nonterminal binding");

    switch (binding.status) {
      case PlatformServiceBindingStatus.bound:
        if (binding.providerBindingReference.length == 0)
          result.addError("binding.provider.reference", field, "Bound provider reference is required");
        break;
      case PlatformServiceBindingStatus.unbound:
        if (binding.providerBindingReference.length || binding.credentialReference.length)
          result.addError("binding.unbound.reference", field, "Terminal binding must clear provider and credential references");
        break;
      case PlatformServiceBindingStatus.creating:
      case PlatformServiceBindingStatus.failed:
      case PlatformServiceBindingStatus.unbinding:
      case PlatformServiceBindingStatus.unbindFailed:
        break;
      default:
        result.addError("binding.status", field ~ ".status", "Unexpected binding status");
        break;
    }
  }
  return result;
}

/// Validate candidate state including the proposed binding; readiness is checked
/// here rather than incorrectly invalidating existing bindings during updates.
ValidationResult validateServiceBindingCreation(TenantId tenant, GlobalAccountId account,
    SubaccountId target, const ServiceInstance instance, ServiceBindingId candidate,
    const BindingConsumerScope[] consumers, const PlatformServiceBinding[] bindings) @safe {
  auto result = validateServiceBindingSnapshot(tenant, account, target, instance, consumers, bindings);
  if (!instance.isReady)
    result.addError("binding.instance.notReady", "instance.status", "New binding requires a ready instance");
  bool found;
  if (candidate.isAssigned) {
    foreach (ref binding; bindings) {
      if (binding.id == candidate) {
        found = true;
        if (binding.status != PlatformServiceBindingStatus.creating ||
            binding.providerBindingReference.length || binding.credentialReference.length)
          result.addError("binding.candidate.state", "candidate", "New binding must start creating without provider references");
      }
    }
  }
  if (!found)
    result.addError("binding.candidate.missing", "candidate", "Candidate binding is required in snapshot");
  return result;
}

/// Check deletion eligibility before invoking ServiceInstance.beginDeletion.
/// Caller ensures complete authorized snapshot, atomic concurrency and provider cleanup.
ValidationResult validateServiceInstanceDeletion(TenantId tenant, GlobalAccountId account,
    SubaccountId target, const ServiceInstance instance, const BindingConsumerScope[] consumers,
    const PlatformServiceBinding[] bindings) @safe {
  auto result = validateServiceBindingSnapshot(tenant, account, target, instance, consumers, bindings);
  if (instance.status != ServiceInstanceStatus.ready && instance.status != ServiceInstanceStatus.failed &&
      instance.status != ServiceInstanceStatus.deletionFailed)
    result.addError("binding.delete.instanceState", "instance.status", "Instance lifecycle does not permit deletion");
  foreach (i, ref binding; bindings)
    if (binding.blocksInstanceDeletion)
      result.addError("binding.delete.blocked", "bindings[" ~ i.to!string ~ "]",
          "Binding cleanup must be confirmed before instance deletion");
  return result;
}

/// Return the candidate ID after checking the complete authorized snapshot.
/// No provider operation, authorization decision or state change is performed.
Outcome!ServiceBindingId validatedServiceBindingCreation(TenantId tenant, GlobalAccountId account,
    SubaccountId target, const ServiceInstance instance, ServiceBindingId candidate,
    const BindingConsumerScope[] consumers, const PlatformServiceBinding[] bindings,
    ErrorContext context = ErrorContext.init) @safe {
  auto validation = validateServiceBindingCreation(tenant, account, target, instance,
      candidate, consumers, bindings);
  return validatedDomainValue(candidate, validation, context);
}

/// Return the instance ID if the supplied snapshot permits beginning deletion.
/// The caller remains responsible for authorization and atomic execution.
Outcome!ServiceInstanceId validatedServiceInstanceDeletion(TenantId tenant, GlobalAccountId account,
    SubaccountId target, const ServiceInstance instance, const BindingConsumerScope[] consumers,
    const PlatformServiceBinding[] bindings, ErrorContext context = ErrorContext.init) @safe {
  auto validation = validateServiceInstanceDeletion(tenant, account, target, instance,
      consumers, bindings);
  ServiceInstanceId id = instance.id;
  return validatedDomainValue(id, validation, context);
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
  auto app = ApplicationId("a");
  auto actor = UserId("operator");
  auto instance = ServiceInstance(tenant);
  instance.id = ServiceInstanceId("001");
  instance.globalAccountId = account;
  instance.subaccountId = target;
  auto consumer = BindingConsumerScope(tenant, account, target, app);
  auto binding = PlatformServiceBinding(tenant);
  binding.id = ServiceBindingId("b");
  binding.globalAccountId = account;
  binding.subaccountId = target;
  binding.serviceInstanceId = instance.id;
  binding.applicationId = app;

  assert(hasIssue(validateServiceBindingCreation(tenant, account, target, instance, binding.id, [consumer], [binding]),
      "binding.instance.notReady"));
  import uim.foundation.core.errors : ErrorCategory;
  auto rejected = validatedServiceBindingCreation(tenant, account, target, instance,
      binding.id, [consumer], [], ErrorContext("bind", "bind-1"));
  assert(rejected.isErr);
  auto error = rejected.error();
  assert(error.category == ErrorCategory.validation && error.context.correlationId == "bind-1");
  assert(error.issues == validateServiceBindingCreation(tenant, account, target, instance,
      binding.id, [consumer], []).issues);
  assert(error.issues.length >= 2);

  instance.markReady("provider-instance", actor);
  auto accepted = validatedServiceBindingCreation(tenant, account, target, instance,
      binding.id, [consumer], [binding]);
  assert(accepted.isOk && accepted.value() == binding.id);
  assert(validatedServiceBindingCreation(TenantId("other"), account, target, instance,
      binding.id, [consumer], [binding]).isErr);
  assert(validateServiceBindingCreation(tenant, account, target, instance, binding.id, [consumer], [binding]).isValid);
  assert(hasIssue(validateServiceBindingCreation(tenant, account, target, instance, binding.id, [consumer], []),
      "binding.candidate.missing"));
  assert(hasIssue(validateServiceBindingSnapshot(tenant, account, target, instance, [], [binding]),
      "binding.consumer.reference"));
  auto foreignConsumer = consumer;
  foreignConsumer.subaccountId = SubaccountId("other");
  assert(hasIssue(validateServiceBindingSnapshot(tenant, account, target, instance, [foreignConsumer], [binding]),
      "binding.consumer.scope"));
  assert(hasIssue(validateServiceBindingSnapshot(tenant, account, target, instance, [consumer, consumer], [binding]),
      "binding.consumer.duplicate"));
  auto changed = binding;
  changed.id = ServiceBindingId.init;
  assert(hasIssue(validateServiceBindingSnapshot(tenant, account, target, instance, [consumer], [changed]), "binding.id"));
  changed = binding;
  changed.tenantId = TenantId("other");
  assert(hasIssue(validateServiceBindingSnapshot(tenant, account, target, instance, [consumer], [changed]), "binding.scope"));
  changed = binding;
  changed.globalAccountId = GlobalAccountId("other");
  assert(hasIssue(validateServiceBindingSnapshot(tenant, account, target, instance, [consumer], [changed]), "binding.scope"));
  changed = binding;
  changed.serviceInstanceId = ServiceInstanceId("other");
  assert(hasIssue(validateServiceBindingSnapshot(tenant, account, target, instance, [consumer], [changed]), "binding.scope"));
  assert(hasIssue(validateServiceBindingSnapshot(tenant, account, target, instance, [consumer], [binding, binding]),
      "binding.duplicate"));
  changed = binding;
  changed.id = ServiceBindingId("b2");
  assert(hasIssue(validateServiceBindingSnapshot(tenant, account, target, instance, [consumer], [binding, changed]),
      "binding.consumer.conflict"));
  assert(hasIssue(validateServiceInstanceDeletion(tenant, account, target, instance, [consumer], [binding]),
      "binding.delete.blocked"));

  binding.markBound("provider-binding", "internal-locator", actor);
  assert(hasIssue(validateServiceBindingCreation(tenant, account, target, instance, binding.id, [consumer], [binding]),
      "binding.candidate.state"));
  instance.beginUpdate(actor);
  assert(validateServiceBindingSnapshot(tenant, account, target, instance, [consumer], [binding]).isValid);
  instance.markReady("provider-instance", actor);
  binding.beginUnbinding(actor);
  binding.markUnbindFailed(actor);
  auto blocked = validatedServiceInstanceDeletion(tenant, account, target, instance,
      [consumer], [binding], ErrorContext("delete", "delete-1"));
  assert(blocked.isErr && blocked.error().context.correlationId == "delete-1");
  assert(blocked.error().issues == validateServiceInstanceDeletion(tenant, account,
      target, instance, [consumer], [binding]).issues);
  assert(hasIssue(validateServiceInstanceDeletion(tenant, account, target, instance, [consumer], [binding]),
      "binding.delete.blocked"));
  binding.beginUnbinding(actor);
  binding.confirmUnbound(actor);
  assert(validateServiceInstanceDeletion(tenant, account, target, instance, [], [binding]).isValid);
  auto eligible = validatedServiceInstanceDeletion(tenant, account, target, instance, [], [binding]);
  assert(eligible.isOk && eligible.value() == instance.id);
  assert(validateServiceBindingCreation(tenant, account, target, instance, changed.id, [consumer], [binding, changed]).isValid);
  instance.beginDeletion(actor);
  assert(hasIssue(validateServiceBindingSnapshot(tenant, account, target, instance, [consumer], [changed]),
      "binding.instance.lifecycle"));
  instance.confirmDeleted(actor);
  assert(validateServiceBindingSnapshot(tenant, account, target, instance, [], [binding]).isValid);
  changed = binding;
  changed.credentialReference = "leftover";
  assert(hasIssue(validateServiceBindingSnapshot(tenant, account, target, instance, [], [changed]),
      "binding.unbound.reference"));
}
