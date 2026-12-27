// SPDX-License-Identifier: Apache-2.0
module uim.domains.management.entities.service_instance;

import uim.domains.management;

@safe:

/// A provisioned (or requested) service offering, not the catalogue entry.
/// Provider operations and the atomic quota reservation belong to the application.
struct ServiceInstance {
  mixin EntityMixin!ServiceInstanceId;

  GlobalAccountId globalAccountId;
  SubaccountId subaccountId;
  ServicePlanId servicePlanId;
  EnvironmentId environmentId; // optional for services not tied to a runtime
  string name;
  ServiceInstanceStatus status = ServiceInstanceStatus.creating;
  int quotaUnits = 1; // units of the referenced plan, not necessarily instance count
  string providerResourceReference; // opaque non-secret identifier, not credentials

  /// Conservatively retain capacity until confirmed cleanup, including failures.
  bool holdsReservation() const {
    return status != ServiceInstanceStatus.deleted;
  }

  bool isReady() const {
    return status == ServiceInstanceStatus.ready;
  }

  void markReady(string resourceReference, UserId by) {
    if (status != ServiceInstanceStatus.creating && status != ServiceInstanceStatus.updating)
      reject("be marked ready");
    if (resourceReference.length == 0)
      throw new ManagementException("Provider resource reference is required", ResultCode.invalid);
    providerResourceReference = resourceReference;
    status = ServiceInstanceStatus.ready;
    updateEntity(by);
  }

  void beginUpdate(UserId by) {
    if (!isReady) reject("be updated");
    status = ServiceInstanceStatus.updating;
    updateEntity(by);
  }

  /// If the provider supplied a non-secret resource reference, preserve it for cleanup.
  void markOperationFailed(UserId by, string resourceReference = "") {
    if (status != ServiceInstanceStatus.creating && status != ServiceInstanceStatus.updating)
      reject("record an operation failure");
    if (resourceReference.length)
      providerResourceReference = resourceReference;
    status = ServiceInstanceStatus.failed;
    updateEntity(by);
  }

  /// Request cleanup of ready or failed resources; uncertain deletion may be retried.
  /// The application must enforce binding/dependency interlocks and coordinate retries.
  void beginDeletion(UserId by) {
    if (status != ServiceInstanceStatus.ready && status != ServiceInstanceStatus.failed &&
        status != ServiceInstanceStatus.deletionFailed)
      reject("be deleted");
    status = ServiceInstanceStatus.deleting;
    updateEntity(by);
  }

  void markDeletionFailed(UserId by) {
    if (status != ServiceInstanceStatus.deleting) reject("record a deletion failure");
    status = ServiceInstanceStatus.deletionFailed;
    updateEntity(by);
  }

  /// Call only after provider confirms absence, not merely acceptance of a delete request.
  void confirmDeleted(UserId by) {
    if (status != ServiceInstanceStatus.deleting) reject("confirm deletion");
    providerResourceReference = "";
    status = ServiceInstanceStatus.deleted;
    updateEntity(by);
  }

  private void reject(string operation) const {
    throw new InvalidStateTransition("ServiceInstance", enumName(status), operation);
  }

  Json toJson() const {
    return entityToJson()
      .set("globalAccountId", idToText(globalAccountId))
      .set("subaccountId", idToText(subaccountId))
      .set("servicePlanId", idToText(servicePlanId))
      .set("environmentId", idToText(environmentId))
      .set("name", name)
      .set("status", enumName(status))
      .set("quotaUnits", quotaUnits)
      .set("providerResourceReference", providerResourceReference);
  }
}

@safe unittest {
  import std.exception : assertThrown;
  auto actor = UserId("operator");
  auto instance = ServiceInstance(TenantId("t"));
  instance.id = ServiceInstanceId("001");
  assert(instance.holdsReservation && !instance.isReady);
  assertThrown!InvalidStateTransition(instance.confirmDeleted(actor));
  assertThrown!ManagementException(instance.markReady("", actor));
  assert(instance.status == ServiceInstanceStatus.creating);
  instance.markReady("provider-001", actor);
  assert(instance.isReady && instance.updatedBy == actor);
  assert(instance.toJson()["id"].get!string == "001");
  assert(instance.toJson()["providerResourceReference"].get!string == "provider-001");
  instance.beginUpdate(actor);
  assert(instance.holdsReservation && !instance.isReady);
  instance.markOperationFailed(actor);
  assert(instance.status == ServiceInstanceStatus.failed && instance.holdsReservation);
  assert(instance.providerResourceReference == "provider-001");
  assertThrown!InvalidStateTransition(instance.markReady("provider-001", actor));
  instance.beginDeletion(actor);
  assert(instance.holdsReservation);
  instance.markDeletionFailed(actor);
  assert(instance.holdsReservation && instance.status == ServiceInstanceStatus.deletionFailed);
  instance.beginDeletion(actor);
  instance.confirmDeleted(actor);
  assert(!instance.holdsReservation && instance.providerResourceReference.length == 0);
  assertThrown!InvalidStateTransition(instance.beginDeletion(actor));

  auto failed = ServiceInstance(TenantId("t"));
  failed.markOperationFailed(actor, "partial-resource");
  assert(failed.holdsReservation && failed.providerResourceReference == "partial-resource");
  failed.beginDeletion(actor);
  failed.confirmDeleted(actor);
  assert(!failed.holdsReservation);
}
