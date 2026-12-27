# Scoped environment provisioning

The existing EnvironmentProvisioner exposes a compatibility entry point, validateProvisioning,
which expects a prefiltered, authorized list of environments. The new
validateScopedProvisioning additionally accepts trusted TenantId, GlobalAccountId and
SubaccountId values and validates the target Subaccount and every Environment record.
It rejects missing identifiers, mixed scope and duplicate environment IDs, including inactive
records. It evaluates multiplicity only if structural validation succeeds and returns the
Foundation ValidationResult with stable codes.

The existing active-subaccount, plan-name and Cloud Foundry/Kyma multiplicity rules are
preserved. Existing creating, active and suspended instances block the same runtime type;
deleting and failed instances do not under the existing isLive rule. This is retained
for compatibility, not a decision about safe concurrent runtime reservation. Any change
in that lifecycle policy requires a separate design and migration. No region, plan-catalog,
entitlement or runtime provisioning validation is added by this change.

Callers must authorize access to the trusted scope, provide a complete consistent snapshot,
and reserve capacity and persist changes atomically (e.g. transactions, revision checks and
appropriate constraints). Pure validation does not establish authorization, snapshot completeness
or concurrency safety. Actual runtime execution belongs to neko-platform; no SAP API
compatibility is claimed.
