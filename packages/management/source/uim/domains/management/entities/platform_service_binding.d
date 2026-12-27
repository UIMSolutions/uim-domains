// SPDX-License-Identifier: Apache-2.0
module uim.domains.management.entities.platform_service_binding;

import uim.domains.management;

@safe:

/// Generic platform binding stages; distinct from database-specific binding models.
enum PlatformServiceBindingStatus {
  creating,
  bound,
  failed,
  unbinding,
  unbindFailed,
  unbound
}

/// Association of a provisioned service instance and a consuming application.
/// Provider binding and credential references are opaque identifiers, never secrets.
struct PlatformServiceBinding {
  mixin EntityMixin!ServiceBindingId;

  GlobalAccountId globalAccountId;
  SubaccountId subaccountId;
  ServiceInstanceId serviceInstanceId;
  ApplicationId applicationId;
  PlatformServiceBindingStatus status = PlatformServiceBindingStatus.creating;
  string providerBindingReference;
  string credentialReference; // opaque store locator, optionally absent; internal persistence only

  /// Even a failed or uncertain provider operation can leave resources/credentials behind.
  bool blocksInstanceDeletion() const {
    return status != PlatformServiceBindingStatus.unbound;
  }

  void markBound(string providerReference, string secretLocator, UserId by) {
    if (status != PlatformServiceBindingStatus.creating) reject("be marked bound");
    if (providerReference.length == 0)
      throw new ManagementException("Provider binding reference is required", ResultCode.invalid);
    providerBindingReference = providerReference;
    credentialReference = secretLocator;
    status = PlatformServiceBindingStatus.bound;
    updateEntity(by);
  }

  void markBindingFailed(UserId by, string providerReference = "", string secretLocator = "") {
    if (status != PlatformServiceBindingStatus.creating) reject("record a binding failure");
    if (providerReference.length) providerBindingReference = providerReference;
    if (secretLocator.length) credentialReference = secretLocator;
    status = PlatformServiceBindingStatus.failed;
    updateEntity(by);
  }

  void beginUnbinding(UserId by) {
    if (status != PlatformServiceBindingStatus.bound && status != PlatformServiceBindingStatus.failed &&
        status != PlatformServiceBindingStatus.unbindFailed)
      reject("begin unbinding");
    status = PlatformServiceBindingStatus.unbinding;
    updateEntity(by);
  }

  void markUnbindFailed(UserId by) {
    if (status != PlatformServiceBindingStatus.unbinding) reject("record an unbinding failure");
    status = PlatformServiceBindingStatus.unbindFailed;
    updateEntity(by);
  }

  /// Call only after provider confirms absence AND credential access is revoked.
  void confirmUnbound(UserId by) {
    if (status != PlatformServiceBindingStatus.unbinding) reject("confirm unbinding");
    providerBindingReference = "";
    credentialReference = "";
    status = PlatformServiceBindingStatus.unbound;
    updateEntity(by);
  }

  private void reject(string operation) const {
    throw new InvalidStateTransition("PlatformServiceBinding", enumName(status), operation);
  }

  /// Public projection deliberately omits the internal credential locator.
  Json toJson() const {
    return entityToJson()
      .set("globalAccountId", idToText(globalAccountId))
      .set("subaccountId", idToText(subaccountId))
      .set("serviceInstanceId", idToText(serviceInstanceId))
      .set("applicationId", idToText(applicationId))
      .set("status", enumName(status))
      .set("providerBindingReference", providerBindingReference);
  }
}

@safe unittest {
  import std.exception : assertThrown;
  auto actor = UserId("operator");
  auto binding = PlatformServiceBinding(TenantId("t"));
  binding.id = ServiceBindingId("b");
  assert(binding.blocksInstanceDeletion);
  assertThrown!InvalidStateTransition(binding.confirmUnbound(actor));
  assertThrown!ManagementException(binding.markBound("", "", actor));
  binding.markBound("provider-binding", "secret-store-locator", actor);
  assert(binding.status == PlatformServiceBindingStatus.bound && binding.updatedBy == actor);
  assert(binding.toJson()["id"].get!string == "b");
  assert(!binding.toJson().toString.canFind("secret-store-locator"));
  binding.beginUnbinding(actor);
  binding.markUnbindFailed(actor);
  assert(binding.blocksInstanceDeletion && binding.credentialReference.length != 0);
  binding.beginUnbinding(actor);
  binding.confirmUnbound(actor);
  assert(!binding.blocksInstanceDeletion && binding.credentialReference.length == 0 &&
      binding.providerBindingReference.length == 0);
  assertThrown!InvalidStateTransition(binding.beginUnbinding(actor));

  auto partial = PlatformServiceBinding(TenantId("t"));
  partial.markBindingFailed(actor, "partial-binding", "partial-locator");
  assert(partial.blocksInstanceDeletion && partial.providerBindingReference == "partial-binding");
  partial.beginUnbinding(actor);
  partial.confirmUnbound(actor);
  assert(!partial.blocksInstanceDeletion);
}
