# Service instance domain contract

A ServiceInstance is a requested or provisioned offering under a service plan,
not a catalogue service or service permission. It reuses EntityMixin,
ServiceInstanceId, ServicePlanId, EnvironmentId, GlobalAccountId and SubaccountId.
Existing status numeric values remain unchanged; deletionFailed and deleted are
appended to the existing ServiceInstanceStatus enum.

## Lifecycle
* creating -> ready / failed
* ready -> updating / deleting
* updating -> ready / failed
* failed -> deleting (cleanup; no speculative provisioning retry)
* deleting -> deletionFailed / deleted
* deletionFailed -> deleting (retry cleanup)
* deleted is terminal. Only provider-confirmed absence permits confirmDeleted.
  Even failed creation, failed deletion and in-flight deletion hold reservation.

For every operation the application authorizes the actor and scope, uses atomic
state/revision checks, and coordinates provider idempotency and reconciliation.
A repeated callback is not blindly applied to the entity. The application must
check binding/dependency interlocks before deleting; this PR does not yet model
bindings. Provider resource reference is an opaque non-secret identifier, never
a token, password, credential or signed URL. No free-form provisioning parameters
or credential payloads are added. Adapters are responsible for sanitized data.

## Validation
validateServiceInstanceSnapshot checks a complete candidate snapshot for one
trusted tenant/account/subaccount and plan, including scoped environment
references, duplicate IDs, positive quotaUnits and status-dependent references.
An optional environment can be omitted for independent services. Historical
deleted instances may retain their old environment ID even if the environment
record has been removed. The entity requires no provider reference when
creation or cleanup has uncertain outcomes. Unknown enum values are invalid
in structural validation; the legacy string conversion defaults remain unchanged
and external adapters must parse untrusted state strictly.

Validation of existing records is independent from provisioning eligibility:
plan availability, status, entitlement, actual capacity and environment readiness
must be checked by the application before provisioning. quotaUnits uses the
referenced plan unit, defaults to one, and does not itself reserve or release
quota. Atomic reservation and actual execution stay in neko-platform. The
binding model and integration with hierarchical quota are separate next steps.
No SAP API compatibility or runtime calls are introduced.
