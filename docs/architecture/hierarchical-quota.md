# Hierarchical quota validation (candidate contract)

This independent UIM/Neko design is inspired by enterprise cloud account
structures. It does not claim SAP API compatibility. It adds
validateHierarchicalQuota as an opt-in validator; the existing flat APIs and
Entitlement serialization remain unchanged.

## Scope and capacity

* One complete candidate hierarchy and entitlement snapshot for one trusted
  tenant, global account and service plan. Reuses validateAccountHierarchy.
* A consuming root Entitlement (neither directoryId nor subaccountId) represents
  granted account capacity; maxQuota on the ServicePlan is an upper bound,
  not a substitute for the actual root grant. Zero plan maximum means unlimited.
* Directory-only and subaccount-only entitlements belong to the respective
  hierarchy nodes. Both target IDs set is ambiguous. There is at most one
  consuming grant for a node/plan. The immediate organizational parent needs
  its own consuming grant; this first contract does not skip directories
  without grants, or pool multiple grants at a node.
* A finite live grant is positive; amounts cannot be negative. Unlimited is
  explicit, independent of the stored numeric assigned amount. Only unlimited
  parents can delegate unlimited capacity. Active and pending grants reserve
  capacity. Revoked and expired records do not reserve capacity.
* quotaUsed is **local live usage**, not rolled-up or historical usage. For
  this strict candidate snapshot inactive grants must have zero local live usage;
  preserve historical metrics separately. quotaRemaining is not authoritative.
  Existing flat data with historical or rolled-up usage must be normalized
  before using this opt-in contract; no migration is performed.
* Finite parent capacity minus local usage must cover direct consuming child
  grants. Each child draws only from its immediate parent. Root 100, directory
  A 60, directory B 40, A1 35, A2 25 is valid: root reserves 100, not 160.
  Subtracting bounded nonnegative amounts avoids overflow.

## Candidate state and boundaries

Validate the entire candidate after a grant change, revocation, capacity
reduction or account movement. Structural validation rejects invalid/foreign
hierarchies, and the quota check rejects missing immediate grants, excess
delegations and duplicate identifiers. An empty entitlement pool is valid.
The check does not allocate or release resources. It validates existing/candidate
capacity even for nonprovisionable plans; catalog availability, provisioning
eligibility, lifecycle orchestration, authorization, consistent snapshots and
atomic persistence/reservation must be enforced by the application/repository.
It is not a migration or a replacement for the flat EntitlementEvaluator.
