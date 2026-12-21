/****************************************************************************************************************
* Copyright: © 2018-2026 Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
* License: Subject to the terms of the Apache 2.0 license, as written in the included LICENSE.txt file.
* Authors: Ozan Nurettin Süel (aka UI-Manufaktur UG *R.I.P*)
*****************************************************************************************************************/
/// An entry of the tenant registry (multi tenancy). The registry lives in
/// the provider tenant (defaultTenant); its administrators onboard
/// tenants (built-in roles plus the tenant's first administrator), change
/// plans and quotas, suspend and offboard them (all data is removed). A
/// tenant's quotas come from its plan unless overridden (> 0); 0 means
/// unlimited. Tenants without an entry (the provider tenant, configured
/// worker tenants) are unlimited.
module uim.domains.events.entities.tenant_entry;

import uim.domains.events;
import uim.foundation.core.datatypes.identifiers.helper;

mixin(ShowModule!());

@safe:

struct TenantEntry {
  mixin TenantEntity!TenantEntryId;

  string name;
  string description;
  TenantPlan plan = TenantPlan.standard;
  TenantStatus status = TenantStatus.active;
  string adminUser = "admin"; /// first administrator of the tenant
  string contactEmail;
  long maxBrokers; /// 0 = plan default
  long maxQueues;
  long maxMessagesPerDay;
  long maxUsers;

  bool isActive() const {
    return status == TenantStatus.active;
  }

  /// The effective quotas (plan defaults, overridden by values > 0).
  TenantQuota quota() const {
    auto q = planQuota(plan);
    if (maxBrokers > 0)
      q.brokers = maxBrokers;
    if (maxQueues > 0)
      q.queues = maxQueues;
    if (maxMessagesPerDay > 0)
      q.messagesPerDay = maxMessagesPerDay;
    if (maxUsers > 0)
      q.users = maxUsers;
    return q;
  }

  void validate() const {
    requireId(id, "tenant");
    requireText(name, "name");
    requireMaxLength(name, 100, "name");
    requireMaxLength(description, 1000, "description");
    requireId(adminUser, "adminUser");
    requireEmail(contactEmail, "contactEmail");
    requireRange(maxBrokers, 0, 10_000, "maxBrokers");
    requireRange(maxQueues, 0, 1_000_000, "maxQueues");
    requireRange(maxMessagesPerDay, 0, 2_000_000_000, "maxMessagesPerDay");
    requireRange(maxUsers, 0, 100_000, "maxUsers");
  }
}

///
unittest {
  TenantEntry t;
  t.id = TenantEntryId.fromValue("acme");
  t.name = "ACME";
  t.plan = TenantPlan.free;
  t.validate();
  assert(t.quota.brokers == 1 && t.isActive);
  t.maxBrokers = 7;
  assert(t.quota.brokers == 7 && t.quota.users == planQuota(TenantPlan.free).users);
  t.contactEmail = "x";
  assert(failsWith(EventMeshErrorKind.invalid, () { t.validate(); }));
}
