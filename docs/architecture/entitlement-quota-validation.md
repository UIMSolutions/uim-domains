# Entitlement quota validation

The management service uses the existing Entity, ServicePlan and Foundation-backed
identifiers. The strict `validateScoped` entry point expects a complete pool
for a trusted TenantId, GlobalAccountId and ServicePlanId. It rejects missing
or foreign references, duplicate IDs and a reassignment ID absent from the pool.
It is an account-level check, not hierarchical quota delegation; directory
and subaccount allocation roll-up must be designed separately to avoid counting
the same grant twice.

Zero plan maximum means unlimited; negative limits or negative quota values
are invalid. A finite request is positive; an unlimited request requires an
unlimited plan. Active and pending assignments consume quota, revoked and
expired assignments do not. An unlimited existing grant conflicts with a
limited plan unless that specific assignment is being replaced.

The legacy `validate` and `assignedQuota` entry points still accept a
pre-filtered pool. An unassigned exception ID now excludes nothing, correcting
the previous accidental omission of unassigned records. Arithmetic is widened
and checked; `assignedQuota` preserves its int return type and throws on an
unrepresentable total. Negative input is rejected rather than silently clamped.
Entity reassignment rejects negative inputs before mutation.

This is validation only. The caller must enforce authorization, use a consistent
snapshot, and reserve/persist quota atomically. No service provisioning or
concurrent reservation mechanism is introduced.
