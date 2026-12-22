# Service instance quota reconciliation

The opt-in `validateServiceInstanceQuota` combines the existing hierarchical
quota and service instance snapshot validators. It does not allocate capacity,
perform provider operations or introduce a new identifier type.

- Pass one complete authorized tenant/global-account/plan snapshot: all directories,
  subaccounts, entitlements, environments referenced by live instances, and
  instance records. Mixed account/plan records or duplicate account-scoped
  instance identities are invalid.
- For an **instance-managed plan**, each consuming subaccount entitlement's
  local `quotaUsed` must equal the sum of `quotaUnits` of that subaccount's
  instances that hold a reservation. Every such instance requires a consuming
  entitlement. Root and directory local usage retain their original semantics.
- Creating, ready, updating, failed, deleting and deletionFailed retain reserved
  units. Only confirmed deleted instances release units. The provider confirmation
  and binding cleanup checks remain obligations of the application.
- Hierarchical limits and direct delegations are checked by the existing validator.
  Totals beyond the existing int quotaUsed representation are rejected, even when
  a plan is unlimited. No clamping or silently dropping usage.
- Plans with additional non-instance subaccount usage or historical usage rolled
  into quotaUsed must be reconciled or use a different policy; do not use this
  strict validator as an automatic data migration.
- The application must enforce eligibility, actor authorization, complete snapshot
  reads, binding/deletion interlocks, and atomic persistence of quota and instance
  transitions, including concurrent reservations. Existing flat and hierarchical
  APIs are unchanged. No SAP compatibility, provider execution or production
  security certification is implied.
